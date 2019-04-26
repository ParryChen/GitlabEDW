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
curl https://raw.githubusercontent.com/git/git/master/contrib/completion/git-prompt.sh >> ~/git-prompt.sh
echo 'source ~/git-prompt.sh' >> ~/.bash_profile

## create global gitignore
git config --global core.excludesfile ~/.gitignore
touch .gitignore
echo '.DS_Store' >> ~/.gitignore
echo '.idea' >> ~/.gitignore

## install the repo
mkdir repos
cd repos
git clone git@gitlab.com:gitlab-data/analytics.git

## install dbt
brew update
brew tap fishtown-analytics/dbt
brew install dbt
dbt --version
mkdir .dbt
cd .dbt
touch profiles.yml
curl https://gitlab.com/emilie/testing-things/raw/master/gitlab_sample_profiles.yml >> ~/profiles.yml
## you will need to edit this file
cd
cd repos/analytics
dbt deps
dbt compile

## install the dbt completion script
curl https://raw.githubusercontent.com/fishtown-analytics/dbt-completion.bash/master/dbt-completion.bash > ~/.dbt-completion.bash
echo 'source ~/.dbt-completion.bash' >> ~/.bash_profile

