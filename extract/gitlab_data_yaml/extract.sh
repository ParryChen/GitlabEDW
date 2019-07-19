#!/bin/bash

curl https://gitlab.com/gitlab-com/www-gitlab-com/raw/master/data/team.yml | yaml2json -o team_yaml.json &&
curl https://gitlab.com/gitlab-com/www-gitlab-com/raw/master/data/location_factors.yml | yaml2json -o location_factors.json &&
curl https://gitlab.com/gitlab-com/www-gitlab-com/raw/master/data/roles.yml | yaml2json -o roles.json