#!/usr/bin/env python3
"""Interactive BLACKSTAR bug reporter with privacy-filtered diagnostic collection."""
from __future__ import annotations

import argparse
import datetime as dt
import os
import pathlib
import shutil
import subprocess
import sys
import tarfile
import tempfile
import urllib.parse

REPOSITORY = "gustavoaraujodemelo2-hue/BLACKSTAR-LINUX"
ISSUE_TEMPLATE = "bug_report.yml"
JOURNALCTL = shutil.which("journalctl") or "/usr/bin/journalctl"
MAX_CAPTURE_BYTES = 2 * 1024 * 1024
MAX_JOURNAL_LINES = 1200

COMPONENTS = {
    "boot": "Inicialização / GRUB / Secure Boot",
    "plasma": "KDE Plasma / área de trabalho",
    "graphics": "Vídeo / GPU / drivers",
    "audio": "Áudio / microfone",
    "network": "Rede / Wi-Fi / Bluetooth",
    "storage": "Discos / USB / armazenamento",
    "packages": "Pacotes / atualizações Debian",
    "installer": "Instalação / mídia live",
    "application": "Aplicativo",
    "hardware": "Outro hardware / periféricos",
    "other": "Outro / não sei identificar",
}
TIMEFRAMES = {
    "hour": ("Última hora", ["--since=1 hour ago"]),
    "day": ("Últimas 24 horas", ["--since=24 hours ago"]),
    "boot": ("Inicialização atual", ["--boot=0"]),
    "previous": ("Inicialização anterior", ["--boot=-1"]),
}


def run_command(args: list[str], timeout: int = 30) -> tuple[str, int]:
    """Run a fixed system command without a shell and return combined output."""
    try:
        result = subprocess.run(
            args, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT, text=True, errors="replace",
            timeout=timeout, check=False,
        )
        output = result.stdout or ""
        if len(output.encode("utf-8", errors="replace")) > MAX_CAPTURE_BYTES:
            output = output[-MAX_CAPTURE_BYTES:]
            output += "\n[BLACKSTAR] Saída truncada por limite de tamanho.\n"
        return output, result.returncode
    except FileNotFoundError:
        return f"[BLACKSTAR] Comando indisponível: {args[0]}\n", 127
    except subprocess.TimeoutExpired as exc:
        raw = exc.stdout or ""
        if isinstance(raw, bytes):
            raw = raw.decode("utf-8", errors="replace")
        return str(raw) + "\n[BLACKSTAR] Comando excedeu o tempo limite.\n", 124
    except OSError as exc:
        return f"[BLACKSTAR] Não foi possível executar {args[0]}: {exc}\n", 126


def dialog(args: list[str]) -> str | None:
    """Show a KDE dialog. None means that the user cancelled it."""
    command = shutil.which("kdialog")
    if not command:
        print("BLACKSTAR Bug Reporter precisa do pacote kdialog.", file=sys.stderr)
        return None
    try:
        result = subprocess.run(
            [command, "--title", "BLACKSTAR — Relatar um problema", *args],
            stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
            stderr=subprocess.PIPE, text=True, errors="replace",
            timeout=300, check=False,
        )
    except (OSError, subprocess.TimeoutExpired):
        return None
    if result.returncode != 0:
        return None
    return result.stdout.strip()


def ask_yes_no(message: str) -> bool:
    return dialog(["--yesno", message, "0", "0"]) is not None


def redact(text: str, redactor: pathlib.Path) -> str:
    """Redact before writing any diagnostic output to disk."""
    if not redactor.is_file():
        raise RuntimeError("O redator de privacidade do BLACKSTAR não foi encontrado.")
    env = os.environ.copy()
    env["BLACKSTAR_REDACT_HOSTNAME"] = os.environ.get("BLACKSTAR_REDACT_HOSTNAME") or os.uname().nodename
    result = subprocess.run(
        [sys.executable, str(redactor)], input=text,
        stdout=subprocess.PIPE, stderr=subprocess.PIPE,
        text=True, errors="replace", env=env, timeout=20, check=False,
    )
    if result.returncode != 0:
        raise RuntimeError("O redator de privacidade falhou; nenhum relatório foi salvo.")
    return result.stdout


def write_text(root: pathlib.Path, relative: str, content: str, redactor: pathlib.Path) -> None:
    destination = root / relative
    destination.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    safe = redact(content, redactor)
    with destination.open("x", encoding="utf-8") as handle:
        os.chmod(destination, 0o600)
        handle.write(safe)


def capture(root: pathlib.Path, relative: str, args: list[str],
            redactor: pathlib.Path, timeout: int = 30) -> tuple[str, int]:
    output, returncode = run_command(args, timeout=timeout)
    write_text(root, relative, output, redactor)
    return output, returncode


def journal_args(timeframe: str, kernel: bool = False) -> list[str]:
    args = [JOURNALCTL, "--no-pager", "--output=short-iso-precise",
            "--priority=warning", f"--lines={MAX_JOURNAL_LINES}"]
    if kernel:
        args.append("--dmesg")
    args.extend(TIMEFRAMES[timeframe][1])
    return args


def permission_problem(output: str, returncode: int) -> bool:
    lowered = output.lower()
    return any(marker in lowered for marker in (
        "permission denied", "insufficient permissions", "not seeing messages"
    )) or (returncode != 0 and "journal" in lowered)


def collect_system_journal(root: pathlib.Path, timeframe: str,
                           redactor: pathlib.Path, allow_admin: bool) -> None:
    """Collect system/kernel warnings; request pkexec only when required."""
    system_args = journal_args(timeframe)
    kernel_args = journal_args(timeframe, kernel=True)
    system_output, system_rc = run_command(system_args, timeout=45)
    kernel_output, kernel_rc = run_command(kernel_args, timeout=45)

    denied = permission_problem(system_output, system_rc) or permission_problem(kernel_output, kernel_rc)
    if denied and allow_admin and shutil.which("pkexec"):
        if ask_yes_no(
            "O sistema restringiu a leitura dos logs globais.\n\n"
            "Autorizar uma solicitação administrativa para ler somente o journal do sistema "
            "e do kernel? Nenhum arquivo será enviado pela internet."
        ):
            system_output, system_rc = run_command(["pkexec", *system_args], timeout=60)
            kernel_output, kernel_rc = run_command(["pkexec", *kernel_args], timeout=60)

    if system_rc != 0:
        system_output += f"\n[BLACKSTAR] journalctl terminou com código {system_rc}.\n"
    if kernel_rc != 0:
        kernel_output += f"\n[BLACKSTAR] journalctl do kernel terminou com código {kernel_rc}.\n"

    write_text(root, "logs/system-journal-warning-and-errors.txt", system_output, redactor)
    write_text(root, "logs/kernel-journal-warning-and-errors.txt", kernel_output, redactor)


def collect_report(root: pathlib.Path, redactor: pathlib.Path, timeframe: str,
                   category: str, application: str) -> None:
    """Collect a bounded allow-list of useful logs and machine facts."""
    root.mkdir(mode=0o700, parents=True, exist_ok=True)

    for source, relative in (
        (pathlib.Path("/etc/os-release"), "system/os-release.txt"),
        (pathlib.Path("/etc/debian_version"), "system/debian-version.txt"),
    ):
        try:
            if source.is_file():
                write_text(root, relative, source.read_text(errors="replace"), redactor)
        except OSError:
            continue

    architecture, _ = run_command(["dpkg", "--print-architecture"])
    kernel, _ = run_command(["uname", "-r"])
    machine, _ = run_command(["uname", "-m"])
    firmware = "UEFI" if pathlib.Path("/sys/firmware/efi").exists() else "BIOS/Legacy ou UEFI não exposto"
    system_summary = (
        f"Data UTC: {dt.datetime.now(dt.timezone.utc).isoformat()}\n"
        f"Arquitetura Debian: {architecture.strip() or 'indisponível'}\n"
        f"Kernel: {kernel.strip() or 'indisponível'}\n"
        f"Arquitetura do kernel: {machine.strip() or 'indisponível'}\n"
        f"Modo de firmware observado: {firmware}\n"
        f"Componente informado: {COMPONENTS.get(category, COMPONENTS['other'])}\n"
        f"Aplicativo/pacote informado: {application or 'não informado'}\n"
        f"Janela solicitada: {TIMEFRAMES[timeframe][0]}\n"
    )
    write_text(root, "system/system-summary.txt", system_summary, redactor)

    package_format = "$" + "{binary:Package}\\t" + "$" + "{Version}\\t" + "$" + "{db:Status-Abbrev}\\n"
    commands = [
        ("hardware/cpu.txt", ["lscpu"]),
        ("hardware/memory.txt", ["free", "-h"]),
        ("hardware/pci-devices-and-drivers.txt", ["lspci", "-nnk"]),
        ("hardware/storage-layout.txt", ["lsblk", "-o", "NAME,TYPE,SIZE,ROTA,TRAN,FSTYPE"]),
        ("hardware/usb-devices.txt", ["lsusb"]),
        ("system/failed-services.txt", ["systemctl", "--failed", "--no-pager", "--plain"]),
        ("system/recent-coredumps-metadata.txt", ["coredumpctl", "list", "--no-pager", "--no-legend", "--since=" + ("1 hour ago" if timeframe == "hour" else "24 hours ago")]),
        ("system/packages-and-versions.tsv", ["dpkg-query", "-W", "-f=" + package_format]),
    ]
    for relative, command in commands:
        capture(root, relative, command, redactor, timeout=30)

    user_args = [JOURNALCTL, "--user", "--no-pager",
                 "--output=short-iso-precise", "--priority=warning",
                 f"--lines={MAX_JOURNAL_LINES}"]
    user_args.extend(TIMEFRAMES[timeframe][1])
    capture(root, "logs/user-session-journal-warning-and-errors.txt",
            user_args, redactor, timeout=45)
    collect_system_journal(root, timeframe, redactor, allow_admin=True)

    # Explicit allow-list only: do not copy /var/log wholesale or include core dumps.
    for source, relative in (
        (pathlib.Path("/var/log/Xorg.0.log"), "logs/Xorg.0.log"),
        (pathlib.Path("/var/log/boot.log"), "logs/boot.log"),
    ):
        try:
            if source.is_file() and not source.is_symlink() and source.stat().st_size <= MAX_CAPTURE_BYTES:
                write_text(root, relative, source.read_text(errors="replace"), redactor)
        except OSError:
            continue


def create_archive(root: pathlib.Path, output_dir: pathlib.Path) -> pathlib.Path:
    if output_dir.is_symlink():
        raise RuntimeError("O diretório de relatórios não pode ser um link simbólico.")
    output_dir.mkdir(mode=0o700, parents=True, exist_ok=True)
    os.chmod(output_dir, 0o700)
    stamp = dt.datetime.now(dt.timezone.utc).strftime("%Y%m%d-%H%M%S-%f")
    archive = output_dir / f"blackstar-bug-report-{stamp}.tar.gz"
    with archive.open("xb") as raw:
        os.chmod(archive, 0o600)
        with tarfile.open(fileobj=raw, mode="w:gz") as bundle:
            for item in sorted(root.rglob("*")):
                if item.is_file() and not item.is_symlink():
                    info = bundle.gettarinfo(str(item), arcname=item.relative_to(root).as_posix())
                    info.uid = 0
                    info.gid = 0
                    info.uname = ""
                    info.gname = ""
                    info.mtime = 0
                    info.mode = 0o600
                    with item.open("rb") as source:
                        bundle.addfile(info, source)
    if archive.stat().st_size > 20 * 1024 * 1024:
        archive.unlink(missing_ok=True)
        raise RuntimeError("O pacote excedeu 20 MiB; gere outro relatório escolhendo um período menor.")
    return archive


def build_issue_url(data: dict[str, str], redactor: pathlib.Path) -> str:
    # User-entered fields can also accidentally contain credentials; sanitize URL prefill.
    safe = {key: redact(value, redactor) for key, value in data.items()}
    params = {
        "template": ISSUE_TEMPLATE,
        "labels": "bug",
        "title": "[Bug] " + safe["title"][:120],
        "component": COMPONENTS.get(safe["category"], COMPONENTS["other"]),
        "application": safe["application"][:120],
        "timeframe": TIMEFRAMES[safe["timeframe"]][0],
        "description": safe["description"][:500],
        "steps": safe["steps"][:500],
    }
    url = f"https://github.com/{REPOSITORY}/issues/new?" + urllib.parse.urlencode(params)
    if len(url) > 7000:
        raise RuntimeError("Os campos informados são longos demais para preencher o formulário automaticamente.")
    return url

def interactive_data() -> dict[str, str] | None:
    menu_items: list[str] = []
    for key, label in COMPONENTS.items():
        menu_items.extend([key, label])
    category = dialog(["--menu", "Onde o problema aconteceu?", "0", "0", "0", *menu_items])
    if category not in COMPONENTS:
        return None

    title = dialog(["--inputbox", "Título curto do problema (obrigatório):", "0", "0"])
    if title is None or not title.strip() or len(title) > 120:
        return None
    application = dialog(["--inputbox", "Aplicativo ou pacote afetado (opcional):", "0", "0"])
    if application is None or len(application) > 120:
        return None
    description = dialog([
        "--inputbox", "O que você estava fazendo e o que aconteceu? (máximo 500 caracteres):",
        "0", "0",
    ])
    if description is None or not description.strip() or len(description) > 500:
        return None
    steps = dialog([
        "--inputbox", "Passos para reproduzir o problema (opcional; máximo 500 caracteres):",
        "0", "0",
    ])
    if steps is None or len(steps) > 500:
        return None

    timeframe_items: list[str] = []
    for key, (label, _) in TIMEFRAMES.items():
        timeframe_items.extend([key, label])
    timeframe = dialog([
        "--menu", "Quando o problema aconteceu? Isso limita os logs coletados.",
        "0", "0", "0", *timeframe_items,
    ])
    if timeframe not in TIMEFRAMES:
        return None

    return {
        "category": category,
        "title": title.strip(),
        "application": application.strip(),
        "description": description.strip(),
        "steps": steps.strip(),
        "timeframe": timeframe,
    }


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--batch", action="store_true", help=argparse.SUPPRESS)
    parser.add_argument("--category", choices=COMPONENTS, default="other")
    parser.add_argument("--title", default="")
    parser.add_argument("--application", default="")
    parser.add_argument("--description", default="")
    parser.add_argument("--steps", default="")
    parser.add_argument("--timeframe", choices=TIMEFRAMES, default="day")
    parser.add_argument("--output-dir", type=pathlib.Path, default=None)
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    redactor = pathlib.Path(__file__).resolve().with_name("blackstar-redact.py")

    if args.batch:
        if not args.title.strip() or not args.description.strip():
            print("--batch exige --title e --description.", file=sys.stderr)
            return 2
        data = {
            "category": args.category,
            "title": args.title.strip()[:120],
            "application": args.application.strip()[:120],
            "description": args.description.strip()[:500],
            "steps": args.steps.strip()[:500],
            "timeframe": args.timeframe,
        }
    else:
        data = interactive_data()
        if data is None:
            return 0

    default_dir = pathlib.Path(
        os.environ.get("XDG_DATA_HOME", pathlib.Path.home() / ".local" / "share")
    ) / "blackstar" / "bug-reports"
    output_dir = args.output_dir or default_dir
    temporary = pathlib.Path(tempfile.mkdtemp(prefix="blackstar-bug-report-"))
    try:
        summary = (
            "BLACKSTAR LINUX — RELATÓRIO DE PROBLEMA\n"
            "=======================================\n\n"
            f"Título: {data['title']}\n"
            f"Componente: {COMPONENTS[data['category']]}\n"
            f"Aplicativo/pacote: {data['application'] or 'não informado'}\n"
            f"Quando: {TIMEFRAMES[data['timeframe']][0]}\n\n"
            "O que aconteceu:\n"
            f"{data['description']}\n\n"
            "Passos para reproduzir:\n"
            f"{data['steps'] or 'não informados'}\n\n"
            "Os logs anexos foram limitados ao período escolhido e passaram pelo redator de privacidade.\n"
            "Revise o arquivo antes de compartilhá-lo. O BLACKSTAR não envia este arquivo automaticamente.\n"
        )
        write_text(temporary, "report-summary.txt", summary, redactor)
        collect_report(temporary, redactor, data["timeframe"], data["category"], data["application"])
        archive = create_archive(temporary, output_dir)
        issue_url = build_issue_url(data, redactor)
        size_mb = archive.stat().st_size / (1024 * 1024)

        if not args.batch:
            dialog(["--textbox", str(temporary / "report-summary.txt"), "760", "520"])
            if ask_yes_no(
                f"Relatório criado:\n{archive}\n\nTamanho: {size_mb:.2f} MiB\n\n"
                "Deseja abrir a pasta para revisar o pacote antes de publicá-lo?"
            ):
                opener = shutil.which("xdg-open")
                if opener:
                    subprocess.Popen([opener, str(output_dir)], stdin=subprocess.DEVNULL,
                                     stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                                     start_new_session=True)
            if ask_yes_no(
                "Abrir o formulário de bugs do BLACKSTAR no GitHub?\n\n"
                "O pacote NÃO será enviado automaticamente. Depois de revisar o formulário, "
                "anexe manualmente o arquivo .tar.gz antes de publicar."
            ):
                opener = shutil.which("xdg-open")
                if opener:
                    subprocess.Popen([opener, issue_url], stdin=subprocess.DEVNULL,
                                     stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                                     start_new_session=True)
                else:
                    dialog(["--msgbox", f"Copie este endereço no navegador:\n{issue_url}", "0", "0"])
            dialog([
                "--msgbox",
                f"Relatório salvo em:\n{archive}\n\n"
                "Anexe esse arquivo ao issue do GitHub somente depois de revisá-lo.",
                "0", "0",
            ])
        else:
            print(archive)
            print(f"size_bytes={archive.stat().st_size}")
        return 0
    except (OSError, RuntimeError, tarfile.TarError, subprocess.SubprocessError) as exc:
        if not args.batch:
            dialog(["--sorry", f"Não foi possível criar o relatório:\n{exc}", "0", "0"])
        print(f"BLACKSTAR Bug Reporter: {exc}", file=sys.stderr)
        return 1
    finally:
        shutil.rmtree(temporary, ignore_errors=True)


if __name__ == "__main__":
    raise SystemExit(main())
