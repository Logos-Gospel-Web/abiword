#!/bin/sh
set -eu

fail() {
    status=$1
    message=$2
    printf 'Status: %s\r\n' "$status"
    printf 'Content-Type: text/plain; charset=utf-8\r\n'
    printf 'Content-Length: %s\r\n\r\n' "${#message}"
    printf '%s' "$message"
    exit 0
}

if [ "${REQUEST_METHOD:-}" != "POST" ]; then
    fail "405 Method Not Allowed" "Method not allowed"
fi

extension=$(printf '%s' "${HTTP_X_FILE_EXTENSION:-}" | tr 'A-Z' 'a-z')
extension=${extension#.}
case "$extension" in
    doc|docx) ;;
    *) fail "415 Unsupported Media Type" "Unsupported file extension" ;;
esac

content_length=${CONTENT_LENGTH:-}
case "$content_length" in
    ''|*[!0-9]*) fail "400 Bad Request" "Invalid content length" ;;
esac
if [ "$content_length" -eq 0 ]; then
    fail "400 Bad Request" "Empty request body"
fi

workdir=$(mktemp -d)
trap 'rm -rf "$workdir"' EXIT
input_file="$workdir/input.$extension"
output_file="$workdir/output.html"

head -c "$content_length" > "$input_file"
received_length=$(wc -c < "$input_file" | tr -d ' ')
if [ "$received_length" -ne "$content_length" ]; then
    fail "400 Bad Request" "Incomplete request body"
fi

if ! HOME="$workdir" abiword -t html -o "$output_file" "$input_file" >/dev/null 2>&1; then
    fail "500 Internal Server Error" "Document conversion failed"
fi

if [ ! -s "$output_file" ]; then
    fail "500 Internal Server Error" "Document conversion produced no output"
fi

printf 'Content-Type: text/html; charset=utf-8\r\n'
printf 'Content-Length: %s\r\n\r\n' "$(wc -c < "$output_file" | tr -d ' ')"
cat "$output_file"
