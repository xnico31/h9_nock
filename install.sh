#!/bin/bash

read -p "🔑 Enter your Nock API Key: " API_KEY
if [[ -z "$API_KEY" ]]; then
    echo "❌ No API Key provided. Aborting."
    exit 1
fi

CPU_THREADS=$(nproc)
AVAIL_MEM_KB=$(grep MemAvailable /proc/meminfo | awk '{print $2}')
THREADS=$(( AVAIL_MEM_KB / 2048 / 1024 ))
[ "$THREADS" -gt "$CPU_THREADS" ] && THREADS=$CPU_THREADS
[ "$THREADS" -lt 1 ] && THREADS=1

MINER_NAME=$(hostname)

mkdir -p h9_nock
cd h9_nock || exit 1

wget -q https://github.com/h9-dev/nock-miner/releases/download/v1.0.1/x-proxy-nock-v1.0.1-1.zip
unzip -q x-proxy-nock-v1.0.1-1.zip
rm x-proxy-nock-v1.0.1-1.zip
cd v1.0.1-1 || exit 1

if [ -f config.yaml ]; then
    sed -i.bak -E "s/^([[:space:]]*apiKey:)[[:space:]]*\".*\"(.*)$/\1 \"$API_KEY\"\2/" config.yaml
else
    echo "❌ config.yaml not found in proxy folder."
    exit 1
fi

if ! command -v screen &> /dev/null; then
    echo "❌ 'screen' is not installed. Please run: sudo apt install screen"
    exit 1
fi

screen -S proxy -dm ./x-proxy-nock-linux-amd64
cd ..

wget -q https://github.com/h9-dev/nock-miner/releases/download/v1.0.1/h9-miner-nock-linux-v1.0.1.zip
unzip -q h9-miner-nock-linux-v1.0.1.zip
rm h9-miner-nock-linux-v1.0.1.zip

if [ -f config.yaml ]; then
    sed -i.bak -E "s/^([[:space:]]*minerName:)[[:space:]]*(#.*)?$/\1 $MINER_NAME \2/" config.yaml
    sed -i -E "s/^([[:space:]]*apiKey:)[[:space:]]*\".*\"(.*)$/\1 \"$API_KEY\"\2/" config.yaml
    sed -i -E 's|^([[:space:]]*proxy:)[[:space:]]*".*"|\1 "http://127.0.0.1:9190"|' config.yaml
    sed -i -E 's/^([[:space:]]*affinityStart:)[[:space:]]*0/\1 -1/' config.yaml
    sed -i -E 's/^([[:space:]]*affinityStep:)[[:space:]]*1/\1 0/' config.yaml
    sed -i -E "s/^([[:space:]]*threads:)[[:space:]]*0/\1 $THREADS/" config.yaml
else
    echo "❌ config.yaml not found in miner folder."
    exit 1
fi

if [ -f ./h9-miner-nock-linux-amd64 ]; then
    screen -S miner -dm ./h9-miner-nock-linux-amd64
else
    echo "❌ h9-miner-nock-linux-amd64 binary not found."
    exit 1
fi

echo "✅ Installation complete."
echo "screen -r proxy"
echo "screen -r miner"
