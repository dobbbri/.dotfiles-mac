#!/bin/bash

chmod 400 $HOME/.ssh/id_ed25519

ssh-add --apple-use-keychain ~/.ssh/id_ed25519
