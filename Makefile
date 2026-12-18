.PHONY: validate build clean

validate:
	bash scripts/validate.sh

build:
	sudo bash scripts/build-iso.sh

clean:
	rm -rf .build-work build-output
