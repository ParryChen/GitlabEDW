## install homebrew
/usr/bin/ruby -e "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/master/install)"

## install git 
brew install git

## install git completion
curl https://raw.githubusercontent.com/git/git/master/contrib/completion/git-completion.bash > ~/git-completion.bash
echo 'source ~/git-completion.bash' >> ~/.bash_profile

## install iterm2
cd ~/Downloads
curl https://iterm2.com/downloads/stable/iTerm2-3_1_7.zip > iTerm2.zip
unzip iTerm2.zip &> /dev/null
mv iTerm.app/ /Applications/iTerm.app
spctl --add /Applications/iTerm.app
rm -rf iTerm2.zip
cd ~/Downloads
mkdir -p ${HOME}/iterm2-colors
cd ${HOME}/iterm2-colors
curl https://github.com/mbadolato/iTerm2-Color-Schemes/zipball/master > iterm2-colors.zip
unzip iterm2-colors.zip
rm iterm2-colors.zip

## install atom
brew cask install atom
## this might ask you for your password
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
touch ~/.gitignore
echo '.DS_Store' >> ~/.gitignore
echo '.idea' >> ~/.gitignore

## add functions to bash_rc
curl https://gitlab.com/gitlab-data/analytics/raw/master/admin/sample_profiles.yml > ~/.bash_rc
source ~/.bash_rc

## install the repo
mkdir ~/repos/
cd ~/repos/
git clone git@gitlab.com:gitlab-data/analytics.git

## install goto
brew install goto
echo -e "\$include /etc/inputrc\nset colored-completion-prefix on" >> ~/.inputrc
cd ~/repos/analytics
goto -r analytics .
## you can now type "goto analytics" and you're in the right place
## gl_open is now an alias to open this on gitlab.com

## install dbt
brew update
brew tap fishtown-analytics/dbt
brew install dbt
dbt --version
mkdir ~/.dbt 
touch ~/.dbt/profiles.yml
curl https://gitlab.com/gitlab-data/analytics/raw/master/admin/sample_profiles.yml >> ~/.dbt/profiles.yml
## you will need to edit this file
cd ~repos/analytics

## install the dbt completion script
curl https://raw.githubusercontent.com/fishtown-analytics/dbt-completion.bash/master/dbt-completion.bash > ~/.dbt-completion.bash
echo 'source ~/.dbt-completion.bash' >> ~/.bash_profile

echo 'source ~/.bashrc' >> ~/.bash_profile

source ~/.bash_profile
