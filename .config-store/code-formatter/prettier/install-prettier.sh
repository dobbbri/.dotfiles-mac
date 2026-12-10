#!/usr/bin/env bash

npm install -D --save-exact prettier prettier-plugin-astro prettier-plugin-tailwindcss

echo ''
echo ''
echo '⚠️ add to package.json'
echo ''
echo '"scripts": {'
echo '  "format": "prettier --write .",'
echo '  "lint": "prettier --whilecheck ."'
echo '},'
