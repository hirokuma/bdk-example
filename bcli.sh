#!/bin/bash
# https://github.com/Blockstream/esplora/tree/fda0475bc6da5571f079a9db1d925f1cb667606d#how-to-run-the-explorer-for-bitcoin-regtest
WALLET_NAME="wallet"
AUTO_GENERATE=15

########################################

function run_nodes() {
  echo "====="
  echo "Start blockstream_esplora"
  echo "====="
  docker run --name blockstream_esplora \
           -p 50001:50001 -p 8094:80 -d\
           --rm -t blockstream/esplora \
           bash -c "/srv/explorer/run.sh bitcoin-regtest explorer"
}

function run_cmd() {
  result=$(docker exec blockstream_esplora /bin/cli $@)
  echo $result | tr -d '\r'
}

function wait_ibd() {
    echo "====="
    echo "Check Bitcoin IBD"
    echo "====="
    while :;
    do
        info=$(run_cmd getblockchaininfo 2> /dev/null)
        ibd=$(echo $info | grep -o '"initialblockdownload": *[^,}]*' | grep -c 'false')
        if [[ "$ibd" -eq 1 ]]; then
            break
        fi
        sleep 1
    done
    echo "done."
}

########################################

if [[ $# == 0 ]]; then
  echo "Help:"
  echo "    $0 start: start bitcoin node and create wallet"
  echo "    $0 stop : stop bitcoin node and remove container"
  echo "    $0 generate      : generatetoaddress 1"
  echo "    $0 generate <NUM>: generatetoaddress <NUM>"
  echo "  other: bitcoin-cli"
  exit 1
fi

CMD=$1
if [[ $# == 1 ]] && [[ "$CMD" == "start" ]]; then
  run_nodes
  wait_ibd
  sleep 1
  while :;
  do
    run_cmd createwallet "$WALLET_NAME" > /dev/null 2>&1
    if [ $? -eq 0 ]; then
      break
    fi
  done
  addr=$(run_cmd getnewaddress 2> /dev/null)
  run_cmd generatetoaddress 101 "$addr" > /dev/null 2>&1
  run_cmd getbalance
elif [[ $# == 1 ]] && [[ "$CMD" == "stop" ]]; then
  run_cmd stop
  sleep 1
  docker stop blockstream_esplora 2> /dev/null
  docker rm blockstream_esplora 2> /dev/null
elif [[ $# == 1 ]] && [[ "$CMD" == "generate" ]]; then
  addr=$(run_cmd getnewaddress)
  run_cmd generatetoaddress 1 "$addr"
elif [[ $# -ge 2 ]] && [[ "$CMD" == "generate" ]]; then
  addr=$(run_cmd getnewaddress)
  if [[ "$2" == "auto" ]]; then
    if [[ $# -ge 3 ]]; then
      AUTO_GENERATE=$3
    fi
    while :; do
      run_cmd generatetoaddress 1 $addr
      sleep $AUTO_GENERATE
    done
  else
    run_cmd generatetoaddress $2 "$addr"
  fi
else
  run_cmd $@
fi
