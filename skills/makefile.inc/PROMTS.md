# Prompts for repositories in org https://github.com/makefile-inc

## Russian

- Этап 1: Написание дефайна или таргета
    ```
    «Напиши новый дефайн INCLUDE_YAML_UTILS в файле 09-yaml.mk по аналогии с 08-docker.mk. Нужны функции yaml_check_valid, yaml_check_valid_file, yaml_extract_key_val и yaml_extract_key_val_from_file. Обязательно проверь экранирование $$ и корректность Bash-синтаксиса».
    «Добавь таргет yaml/validate с параметрами YAML_FILE и ALLOW_EMPTY, использующий INCLUDE_YAML_UTILS. Не забудь про .PHONY и корректную обработку кодов возврата».
  ```

- Этап 2: Документирование в коде и README.md
  ```
    «Задокументируй все публичные функции в INCLUDE_YAML_UTILS и таргет yaml/validate в коде файла 09-yaml.mk, а затем обнови соответствующие разделы в README.md с рабочими примерами использования».
  ```
- Этап 3: Проверка перед коммитом (в dev-контейнере)
  ```
  «Проверь все измененные .mk файлы на соответствие правилам makefile-inc: нет ли потерянных $$, пробелов после \, незакрытых кавычек и расхождений между кодом, make help и README.md».
  ```
- Этап 4: Генерация описания Pull Request
  ```
    «Посмотри git diff main...HEAD и составь описание Pull Request для этого репозитория по стандарту организации makefile-inc».
  ```
