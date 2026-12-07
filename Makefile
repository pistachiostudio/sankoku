# VSS のバージョンは固定する（latest だと差し替えや破壊的変更がそのまま本番に入るため）
# 上げるときは VSS_VERSION と VSS_SHA256_* を一緒に更新する
# （ハッシュは gh api repos/veltiosoft/vss/releases/tags/<版> -q '.assets[] | "\(.name) \(.digest)"' で見られる）
VSS_VERSION ?= v2026.12.0
VSS_RELEASE_URL = https://github.com/veltiosoft/vss/releases/download/$(VSS_VERSION)
VSS_SHA256_LINUX_AMD64 ?= 778603a07120eabcad5c219eba278dddf2ed616239d446d58137d170be5eb31c
VSS_SHA256_DARWIN_ARM64 ?= deb22efe0733cd70333216c220ccb4994055f077b8f2f58f34c13ff2064a60ff
VSS_SHA256_WINDOWS_AMD64 ?= 42877abc2a0b803b81d26d3fad5301ebf2629c66a660b6315a4898b7eb0f64d4

clean:
	rm -rf ./vss_* ./vss

# 2026.x のアーカイブには LICENSE と THIRD_PARTY_NOTICES.md も入っている。
# ルートに展開すると THIRD_PARTY_NOTICES.md がページとして公開されるので、本体だけ取り出す。
# Intel Mac（darwin_amd64）向けのバイナリは 2026.x では配布されていない。

# for linux (CI もこれを使う)
setup: clean
	curl -fsSLO $(VSS_RELEASE_URL)/vss_linux_amd64.tar.gz
	echo "$(VSS_SHA256_LINUX_AMD64)  vss_linux_amd64.tar.gz" | sha256sum -c -
	tar -xvf vss_linux_amd64.tar.gz vss
	chmod +x vss

# for macOS (Apple Silicon)
setup-mac: clean
	curl -fsSLO $(VSS_RELEASE_URL)/vss_darwin_arm64.tar.gz
	echo "$(VSS_SHA256_DARWIN_ARM64)  vss_darwin_arm64.tar.gz" | shasum -a 256 -c -
	tar -xvf vss_darwin_arm64.tar.gz vss
	chmod +x vss

setup-win: clean
	curl -fsSLO $(VSS_RELEASE_URL)/vss_windows_amd64.zip
	echo "$(VSS_SHA256_WINDOWS_AMD64)  vss_windows_amd64.zip" | sha256sum -c -
	unzip -o vss_windows_amd64.zip vss.exe

# ビルド前処理（info.json / slides.json / activity_logs.json 等を生成）
generate:
	@echo "Generating info banner..."
	@node generate-info.js || echo "Warning: Node.js not found, skipping info generation"
	@echo "Generating slides list..."
	@node generate-slides-list.js || echo "Warning: Node.js not found, skipping slides list generation"
	@echo "Generating logs..."
	@node generate-logs.js || echo "Warning: Node.js not found, skipping logs generation"

# v2026.10.1 から vss build が dist/.gitignore（中身は `*`）を作る。
# Pages のアーティファクトに入って公開されないよう消しておく
build: generate
	@echo "Building site..."
	./vss build
	rm -f dist/.gitignore

build-win: generate
	@echo "Building site..."
	./vss.exe build
	rm -f dist/.gitignore

serve: generate
	@echo "Starting development server..."
	./vss serve

serve-win: generate
	@echo "Starting development server..."
	./vss.exe serve

resize-images:
	@echo "Resizing images in static/slides..."
	python3 resize-images.py

resize-images-win:
	@echo "Resizing images in static/slides..."
	py -3 resize-images.py