#!/bin/bash

## install homebrew
/usr/bin/ruby -e "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/master/install)"

## install git 
brew install git

## install git completion
curl https://raw.githubusercontent.com/git/git/master/contrib/completion/git-completion.bash > ~/git-completion.bash
echo 'source ~/git-completion.bash' >> ~/.bash_profile

## install iterm2
brew cask install iterm2

## install atom
brew cask install atom
atom --version
echo 'export EDITOR="atom --wait"' >> ~/.bash_profile

## install bash completion
brew install bash-completion

## update terminal prompt
echo 'GIT_PS1_SHOWDIRTYSTATE=1' >> ~/.bash_profile
echo 'GIT_PS1_SHOWUNTRACKEDFILES=1' >> ~/.bash_profile
curl https://raw.githubusercontent.com/git/git/master/contrib/completion/git-prompt.sh >> ~/git-prompt.sh
echo 'source ~/git-prompt.sh' >> ~/.bash_profile

## create global gitignore
git config --global core.excludesfile ~/.gitignore
touch .gitignore
echo '.DS_Store' >> ~/.gitignore
echo '.idea' >> ~/.gitignore

## add functions to bash_rc
curl https://gitlab.com/gitlab-data/analytics/raw/master/admin/sample_profiles.yml > ~/.bash_rc
source ~/.bash_rc

## install the repo
mkdir repos
cd repos
git clone git@gitlab.com:gitlab-data/analytics.git

## install goto
brew install goto
echo -e "\$include /etc/inputrc\nset colored-completion-prefix on" >> ~/.inputrc
cd analytics
goto -r analytics .
## you can now type "goto analytics" and you're in the right place
## gl_open is now an alias to open this on gitlab.com

## install dbt
brew update
brew tap fishtown-analytics/dbt
brew install dbt
dbt --version
mkdir .dbt 
touch .dbt/profiles.yml
curl https://gitlab.com/gitlab-data/analytics/raw/master/admin/sample_profiles.yml >> ~/profiles.yml
## you will need to edit this file
cd ~repos/analytics
dbt deps
dbt compile

## install the dbt completion script
curl https://raw.githubusercontent.com/fishtown-analytics/dbt-completion.bash/master/dbt-completion.bash > ~/.dbt-completion.bash
echo 'source ~/.dbt-completion.bash' >> ~/.bash_profile

