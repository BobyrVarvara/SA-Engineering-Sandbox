# Шпаргалка по git

[Git. краткое руководство по терминалу](https://github.com/netology-code/guides/blob/master/git-terminal/git-terminal.md)
## Порядок действий:
1. Установить Visual Studio Code
2. В Visual Studio Code установить плагин All in one
3. Установить git

## Команды git в командной строке (терминале)

Важно: git строг к ошибкам, нужно корректно вводить команды с учетом пробелов, тире и тп., без опечаток

| Что сделать | Команда | Примечание | 
| :--- | :--- | :--- |
|Запустить командную строку (терминал) | git bash| В поле поиска Windows |
|Проверить версию git| git --version |   |
|Настроить имя для подписи ко всем изменениям в проекте| git config --global user.name "*Имя*" |   |
|Настроить email для подписи ко всем изменениям в проекте| git config --global user.email "*email@google.com*" |   |
|Проверить, что все настройки применились| git config --global --list  |   |
|Установить правильное окончание строк| 1. git config --global core.autocrlf true  <br> 2. git config --global core.safecrlf warn <br> 3. git config --global core.quotepath off|   |
|Установить имя основной ветки по умолчанию|git config --global init.defaultBranch main  |   |
|Узнать подробную подсказку по всем доступным командам|git help -g  |   |
|Узнать подсказку по конкретной команде|git help *команда*  |Например *git help **config*** , открыть в браузере, для выхода **q**   |
|Сгенерировать SSH ключ<br>|1. ssh-keygen <br> 2. cat ~ *ввести путь* |   |
|Сгенерировать SSH ключ шифрование ed25519 (если папка Пользователя в системе названа в Кириллице)  |1. mkdir -p /c/tmp <br> 2. ssh-keygen -t ed25519 -C "*your_email@example.com*" <br> 3. ввести адрес папки /c/tmp/id_ed25519 <br> 4. cat /c/tmp/id_ed25519.pub| |
|Открыть терминал git для папки|ПКМ на папке - Open Git Bash here  |   |
|Проверить папку, не привязан ли репозиторий| git remote -v  |   |
|Создать связь между локальным и удалёнными репозиториями  |git remote add origin *ссылка на папку удалённого репозитория*  |  |
|Удалить связь между локальным и удалёнными репозиториями |git remote remove origin  |   |
|Отправить в удаленный репозиторий   |git push -u origin main  |   |
|   |  |   |
|   |  |   |
|   |  |   |
|   |  |   |
