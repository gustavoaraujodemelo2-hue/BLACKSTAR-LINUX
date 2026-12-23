.PHONY: validate build clean

validate:
	bash scripts/validate.sh

build:
	sudo bash scripts/build-base-iso.sh

clean:
	rm -rf .build-base-work .build-calamares-work .build-qemu-diagnostic-work .build-calamares-qemu-diagnostic-work build-output build-output-calamares build-output-qemu-diagnostic build-output-calamares-qemu-diagnostic
