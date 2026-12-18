.PHONY: validate build clean

validate:
	bash scripts/validate.sh

build:
	sudo bash scripts/build-base-iso.sh

clean:
	rm -rf .build-base-work build-output
