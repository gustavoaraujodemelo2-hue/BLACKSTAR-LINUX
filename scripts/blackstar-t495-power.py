#!/usr/bin/env python3
"""Optional KDE control for the tested ThinkPad T495 AMDGPU power action."""

from __future__ import annotations

import argparse
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path
from typing import Callable, Sequence

PPD_ACTION = "amdgpu_dpm"
PPD_COMMAND = "powerprofilesctl"
GPU_VENDOR = "0x1002"
GPU_DEVICE = "0x15d8"
TARGET_PRODUCT = re.compile(r"^20N[JK]", re.IGNORECASE)
TITLE = "BRASIL Linux — Economia de energia da Radeon"


class SupportError(RuntimeError):
    """The current hardware/software does not meet the supported target."""


def detect_t495(sysfs_root: Path = Path("/sys")) -> tuple[str, str]:
    """Return vendor and product name for a supported ThinkPad T495 family."""
    dmi = sysfs_root / "class/dmi/id"
    try:
        vendor = (dmi / "sys_vendor").read_text(encoding="utf-8").strip()
        product = (dmi / "product_name").read_text(encoding="utf-8").strip()
    except OSError as exc:
        raise SupportError("Não foi possível identificar o fabricante e o modelo do notebook.") from exc

    if vendor.casefold() != "lenovo" or not TARGET_PRODUCT.match(product):
        raise SupportError(
            "Este ajuste é específico do Lenovo ThinkPad T495 (tipos 20NJ/20NK). "
            "Nenhuma configuração foi alterada."
        )
    return vendor, product


def find_supported_gpu(sysfs_root: Path = Path("/sys")) -> Path:
    """Find the T495 Picasso/Raven 2 GPU and its AMDGPU DPM control."""
    devices = sysfs_root / "bus/pci/devices"
    try:
        entries = sorted(devices.iterdir())
    except OSError as exc:
        raise SupportError("O inventário PCI do kernel não está disponível.") from exc

    for entry in entries:
        try:
            vendor = (entry / "vendor").read_text(encoding="ascii").strip().lower()
            device = (entry / "device").read_text(encoding="ascii").strip().lower()
            driver = (entry / "driver").resolve(strict=True).name
        except OSError:
            continue

        if vendor != GPU_VENDOR or device != GPU_DEVICE or driver != "amdgpu":
            continue

        control = entry / "power_dpm_force_performance_level"
        if control.is_file() and os.access(control, os.R_OK):
            return control

    raise SupportError(
        "A Radeon Vega 10 (PCI 1002:15d8) com o driver amdgpu e controle DPM "
        "não foi encontrada. Nenhuma configuração foi alterada."
    )


def parse_action_enabled(output: str, action_name: str = PPD_ACTION) -> bool:
    """Parse the action state reported by powerprofilesctl list-actions."""
    current_action: str | None = None
    for raw_line in output.splitlines():
        line = raw_line.strip()
        if not line:
            current_action = None
            continue
        key, separator, value = line.partition(":")
        if not separator:
            continue
        if key.strip().casefold() in {"action", "name"}:
            current_action = value.strip()
            continue
        if current_action == action_name and key.strip().casefold() == "enabled":
            normalized = value.strip().casefold()
            if normalized in {"true", "yes", "1", "enabled"}:
                return True
            if normalized in {"false", "no", "0", "disabled"}:
                return False
            break
    raise SupportError(
        "O Power Profiles Daemon não informou o estado da ação amdgpu_dpm. "
        "Verifique se a versão 0.30 ou posterior está instalada."
    )


def run_powerprofilesctl(
    arguments: Sequence[str],
    runner: Callable[..., subprocess.CompletedProcess[str]] = subprocess.run,
) -> str:
    """Run a Power Profiles Daemon client command as the active desktop user."""
    executable = shutil.which(PPD_COMMAND)
    if not executable:
        raise SupportError("O power-profiles-daemon não está instalado ou powerprofilesctl não está disponível.")

    try:
        result = runner(
            [executable, *arguments],
            check=False,
            capture_output=True,
            text=True,
            timeout=20,
        )
    except (OSError, subprocess.TimeoutExpired) as exc:
        raise SupportError(f"Não foi possível consultar o Power Profiles Daemon: {exc}") from exc

    if result.returncode != 0:
        detail = (result.stderr or result.stdout or "").strip()
        raise SupportError(detail or f"powerprofilesctl terminou com código {result.returncode}.")
    return result.stdout


def get_action_state(
    runner: Callable[..., subprocess.CompletedProcess[str]] = subprocess.run,
) -> bool:
    return parse_action_enabled(run_powerprofilesctl(["list-actions"], runner=runner))


def configure_action(
    enabled: bool,
    runner: Callable[..., subprocess.CompletedProcess[str]] = subprocess.run,
) -> bool:
    """Configure only the PPD AMDGPU DPM action; do not write sysfs directly."""
    verb = "--enable" if enabled else "--disable"
    run_powerprofilesctl(["configure-action", PPD_ACTION, verb], runner=runner)
    return get_action_state(runner=runner)


def enable_default_if_eligible(
    sysfs_root: Path = Path("/sys"),
    state_dir: Path = Path("/var/lib/brasil-linux"),
    runner: Callable[..., subprocess.CompletedProcess[str]] = subprocess.run,
    live_marker: Path = Path("/run/live/medium"),
) -> str:
    """Enable the tested AMDGPU action once, only on an installed T495."""
    if live_marker.exists():
        return "live-session"

    try:
        _vendor, product = detect_t495(sysfs_root)
        find_supported_gpu(sysfs_root)
    except SupportError:
        return "unsupported"

    marker = state_dir / "t495-amdgpu-dpm-default-applied"
    if marker.exists():
        return "already-applied"

    # The official PPD setting persists across reboot in its state.ini.
    if not get_action_state(runner=runner):
        configure_action(True, runner=runner)

    try:
        state_dir.mkdir(parents=True, exist_ok=True)
        marker.touch(mode=0o644, exist_ok=True)
    except OSError as exc:
        raise SupportError(f"A ação foi configurada, mas não foi possível registrar a aplicação única: {exc}") from exc

    return f"enabled:{product}"


def read_current_dpm(control: Path) -> str:
    try:
        return control.read_text(encoding="ascii").strip()
    except OSError:
        return "indisponível"


def run_dialog(arguments: Sequence[str]) -> int:
    try:
        result = subprocess.run(
            ["kdialog", *arguments],
            check=False,
            timeout=60,
        )
    except (OSError, subprocess.TimeoutExpired):
        return 127
    return result.returncode


def show_message(kind: str, message: str) -> None:
    if shutil.which("kdialog"):
        run_dialog([f"--{kind}", message, "--title", TITLE])
    else:
        print(f"{TITLE}\n{message}")


def run_gui(sysfs_root: Path = Path("/sys")) -> int:
    try:
        _vendor, product = detect_t495(sysfs_root)
        control = find_supported_gpu(sysfs_root)
        enabled = get_action_state()
    except SupportError as exc:
        show_message("error", str(exc))
        return 2

    current_dpm = read_current_dpm(control)
    if enabled:
        question = (
            f"{product}: a integração oficial amdgpu_dpm está ativada.\n\n"
            f"Valor DPM atual da GPU: {current_dpm}.\n\n"
            "Ao desativar, o Power Profiles Daemon deixa de alterar o DPM da GPU "
            "quando você troca de perfil. Deseja desativar essa integração?"
        )
        target_state = False
    else:
        question = (
            f"{product}: a integração oficial amdgpu_dpm está desativada.\n\n"
            "Ao ativar, o Power Profiles Daemon poderá colocar a Radeon Vega 10 "
            "em estado DPM baixo quando o perfil Economia de energia estiver "
            "selecionado e retornar ao controle automático no perfil Equilibrado.\n\n"
            "Isso afeta somente a GPU: não habilita AMD P-State nem corrige o "
            "backend de perfis da CPU, que pode continuar aparecendo como "
            "indisponível neste modelo. A economia real de bateria depende da "
            "carga de trabalho. Deseja ativar a integração?"
        )
        target_state = True

    if not shutil.which("kdialog"):
        print(question)
        return 2
    choice = run_dialog(["--yesno", question, "--title", TITLE])
    if choice != 0:
        return 0

    try:
        confirmed_state = configure_action(target_state)
    except SupportError as exc:
        show_message("error", f"A configuração não foi alterada com sucesso.\n\n{exc}")
        return 1

    status = "ativada" if confirmed_state else "desativada"
    current_dpm = read_current_dpm(control)
    show_message(
        "msgbox",
        f"Integração amdgpu_dpm {status}.\n\n"
        f"Perfil atual: {run_powerprofilesctl(['get']).strip()}\n"
        f"Valor DPM atual da GPU: {current_dpm}.\n\n"
        "A preferência foi salva pelo próprio Power Profiles Daemon. "
        "Você pode alterar esta opção novamente por este aplicativo.",
    )
    return 0


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Controle opcional da ação AMDGPU DPM para ThinkPad T495 compatível."
    )
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--status", action="store_true", help="Mostra o suporte e o estado atual sem alterar nada.")
    group.add_argument("--enable", action="store_true", help="Ativa a ação oficial amdgpu_dpm.")
    group.add_argument("--disable", action="store_true", help="Desativa a ação oficial amdgpu_dpm.")
    group.add_argument(
        "--enable-default-if-eligible",
        action="store_true",
        help="Habilita uma única vez a ação no ThinkPad T495/Radeon compatíveis.",
    )
    args = parser.parse_args(argv)

    if args.enable_default_if_eligible:
        try:
            result = enable_default_if_eligible()
        except SupportError as exc:
            print(f"Não foi possível ativar o padrão de energia do T495: {exc}", file=sys.stderr)
            return 1
        if result == "unsupported":
            print("Modelo/GPU fora do alvo T495; nenhuma alteração realizada.")
        elif result == "already-applied":
            print("Padrão do T495 já aplicado anteriormente; preferência atual preservada.")
        else:
            print("Ação amdgpu_dpm ativada para o padrão do T495; Balanced mantém DPM em auto.")
        return 0

    try:
        _vendor, product = detect_t495()
        control = find_supported_gpu()
        enabled = get_action_state()
        current_dpm = read_current_dpm(control)
        if args.status:
            print(f"Modelo: {product}")
            print(f"Ação {PPD_ACTION}: {'ativada' if enabled else 'desativada'}")
            print(f"Estado DPM atual da GPU: {current_dpm}")
            print(f"Perfil PPD selecionado: {run_powerprofilesctl(['get']).strip()}")
            return 0
        if args.enable or args.disable:
            result = configure_action(args.enable)
            print(f"Ação {PPD_ACTION}: {'ativada' if result else 'desativada'}")
            return 0
    except SupportError as exc:
        print(f"Não foi possível aplicar o ajuste do T495: {exc}", file=sys.stderr)
        return 2

    return run_gui()


if __name__ == "__main__":
    raise SystemExit(main())
