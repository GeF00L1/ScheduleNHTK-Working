# НХТК AI · 2.0.0+16

- [PR #11](https://github.com/GeF00L1/ScheduleNHTK-Working/pull/11), [#12](https://github.com/GeF00L1/ScheduleNHTK-Working/pull/12) и [#13](https://github.com/GeF00L1/ScheduleNHTK-Working/pull/13) включают помощника, объёмную анимацию атома, выбор роли, расписание и настройки. Группа сразу под приветствием. Карта в этот выпуск не входит.
- [Сайт](https://schedulenhtk.vercel.app/) и общий API работают. На рабочем сайте проверены локальные вопросы и полный ответ облачной модели. [Правила](assets/ai/rules.json) совпадают с PWA. Ключи и лимиты описаны в [AI_SETUP.md](https://github.com/GeF00L1/ScheduleNHTK-Working-PWA/blob/main/AI_SETUP.md).
- Пройдены статический анализ, 59 тестов Flutter и 3 проверки скриптов. Дополнительно сверены предметы и аудитории по данным двух групп. [Сборки GitHub Actions](https://github.com/GeF00L1/ScheduleNHTK-Working/actions/runs/51247873084) соответствуют коду приложения в ad7b43a.
- [Релиз 2.0.0](https://github.com/GeF00L1/ScheduleNHTK-Working/releases/tag/v2.0.0%2B16). Подпись APK совпадает с 1.6.5. IPA содержит WidgetKit и требует подписи. На физических устройствах установку не проверяли.
- Дальше наблюдать за расходом бесплатных квот и обратной связью. Бесплатных квот недостаточно для 5–10 тысяч облачных запросов в день.
