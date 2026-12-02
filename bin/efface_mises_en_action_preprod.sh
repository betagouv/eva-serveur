#!/bin/bash

# À lancer depuis un poste de développement (CLI scalingo connectée)
set -e

scalingo --region osc-fr1 --app eva-serveur-preprod run bundle exec rake reviewapp:efface_mises_en_action
