# Copyright (c) 2026 yuumei-02.
# See the license file for more information.

.ONESHELL:

build: setup
	dart compile exe --target-os=linux ./chibistack/main.dart
	mv ./chibistack/main.exe ./build/bin/chibistack

setup:
	mkdir -p ./build/bin

