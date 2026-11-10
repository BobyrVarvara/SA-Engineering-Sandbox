# Шпаргалка по git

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
|Установить правильное окончание строк| git config --global core.autocrlf true  <br>git config --global core.safecrlf warn <br>git config --global core.quotepath off|   |
|Установить имя основной ветки по умолчанию|git config --global init.defaultBranch main  |   |
|Узнать подробную подсказку по всем доступным командам|git help -g  |   |
|Узнать подсказку по конкретной команде|git help *команда*  |Например *git help **config*** , открыть в браузере, для выхода **q**   |
|Сгенерировать SSH ключ<br>   |ssh-keygen <br> cat ~ *ввести путь* |   |
|Сгенерировать SSH ключ   |ssh-keygen -t ed25519 -C "*your_email@example.com*" |   |
|Вывести к    |cat ~   |   |
|   |  |   |
|   |  |   |
|   |  |   |
|   |  |   |
|   |  |   |
|   |  |   |
|   |  |   |
|   |  |   |
|   |  |   |
