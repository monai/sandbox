if [ -d /opt/npm/bin ] && [ -O /opt/npm ]; then
    export NPM_CONFIG_PREFIX=/opt/npm
    export PATH="$NPM_CONFIG_PREFIX/bin:$PATH"
fi
