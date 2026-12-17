.PHONY: build desktop saver clean

build: saver desktop

desktop saver:
	@bash scripts/build.sh $@

clean:
	rm -rf build

.PHONY: test package
test:
	xcrun clang -O2 -fobjc-arc -framework Cocoa -framework ScreenSaver tests/ScreenSaver.m -o build/check-saver
	build/check-saver

package:
	bash scripts/package.sh
