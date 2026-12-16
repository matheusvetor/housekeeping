.PHONY: build app run install test clean

APP := build/Housekeeping.app

build:
	swift build

app:
	./scripts/build-app.sh release

run: app
	-pkill -x Housekeeping
	open $(APP)

install: app
	-pkill -x Housekeeping
	rm -rf /Applications/Housekeeping.app
	cp -R $(APP) /Applications/Housekeeping.app
	open /Applications/Housekeeping.app

test:
	swift test

clean:
	rm -rf .build build
