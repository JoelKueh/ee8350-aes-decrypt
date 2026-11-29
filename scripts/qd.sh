echo -n "$1" | xxd -r -p | openssl enc -aes-128-ecb -d -nopad -K $2 | xxd
