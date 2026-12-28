#!/usr/bin/env bash
# Gera o .exe ou o .apk do jogo em saida/. É o que o GitHub roda a cada release (.github/workflows/release.yml).
#   ferramentas/exportar_jogo.sh windows 0.3.0
#   ferramentas/exportar_jogo.sh android 0.3.0
# Precisa do Godot e dos modelos de exportação. O Android precisa também de ANDROID_HOME, JAVA_HOME e da chave:
#   GODOT_ANDROID_KEYSTORE_RELEASE_PATH, GODOT_ANDROID_KEYSTORE_RELEASE_USER, GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
set -euo pipefail
alvo=${1:?windows ou android}; versao=${2:?versão, como 0.3.0}
if [[ ! $versao =~ ^([0-9]{1,3})\.([0-9]{1,2})\.([0-9]{1,2})$ ]]; then
	echo "Versão inválida: \"$versao\". Use três números, como 0.3.0." >&2; exit 1
fi
# o Android só atualiza se este número crescer: 0.3.0 vira 300, 1.2.3 vira 10203
codigo=$((10#${BASH_REMATCH[1]} * 10000 + 10#${BASH_REMATCH[2]} * 100 + 10#${BASH_REMATCH[3]}))
raiz=$(cd "$(dirname "$0")/.." && pwd); cd "$raiz"
case $alvo in
	windows) perfil=Windows; arquivo="$raiz/saida/windows/LilysDreamland-$versao.exe" ;;
	android) perfil=Android; arquivo="$raiz/saida/android/LilysDreamland-$versao.apk" ;;
	*) echo "Alvo desconhecido: $alvo" >&2; exit 1 ;;
esac

# a versão da release vale só durante a exportação; os arquivos do projeto voltam ao que eram
guarda=$(mktemp -d); cp jogo/export_presets.cfg jogo/project.godot "$guarda/"
trap 'cp "$guarda/export_presets.cfg" "$guarda/project.godot" jogo/; rm -rf "$guarda"' EXIT
sed -i -E "s|^version/code=.*|version/code=$codigo|; s|^version/name=.*|version/name=\"$versao\"|" jogo/export_presets.cfg
sed -i -E "s|^config/version=.*|config/version=\"$versao\"|" jogo/project.godot

if [[ $alvo == android ]]; then
	: "${ANDROID_HOME:?}" "${JAVA_HOME:?}" "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:?}" "${GODOT_ANDROID_KEYSTORE_RELEASE_USER:?}" "${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:?}"
	# o Godot só lê os caminhos do SDK e do Java nas configurações do editor
	ajustes="${XDG_CONFIG_HOME:-$HOME/.config}/godot/editor_settings-4.7.tres"
	if [[ ! -f $ajustes ]]; then
		mkdir -p "$(dirname "$ajustes")"
		printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\nexport/android/android_sdk_path = "%s"\nexport/android/java_sdk_path = "%s"\n' "$ANDROID_HOME" "$JAVA_HOME" > "$ajustes"
	fi
fi

mkdir -p "$(dirname "$arquivo")"; rm -f "$arquivo"
godot --headless --path jogo --import
godot --headless --path jogo --export-release "$perfil" "$arquivo"
# o Godot às vezes termina sem erro e sem arquivo
[[ -s $arquivo ]] || { echo "O Godot não gerou $arquivo" >&2; exit 1; }
if [[ $alvo == android ]]; then
	ferramentas_sdk=$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -1)
	"$ferramentas_sdk/apksigner" verify --print-certs "$arquivo" | grep SHA-256
	"$ferramentas_sdk/aapt2" dump badging "$arquivo" | grep -E "^package:"
fi
ls -lh "$arquivo"
