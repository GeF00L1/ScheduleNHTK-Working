#!/usr/bin/env node

/**
 * Локальный CLI для создания и проверки announcements в ../notifications.json.
 * Не содержит сетевого кода, API-клиентов или учётных данных.
 */
import { randomUUID } from 'node:crypto';
import { readFile, writeFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const SCRIPT_DIR = path.dirname(fileURLToPath(import.meta.url));
const DATA_FILE = path.resolve(SCRIPT_DIR, '../../notifications.json');
const MAX_TITLE_LENGTH = 120;
const MAX_BODY_LENGTH = 1000;
const ID_PATTERN = /^[a-zA-Z0-9][a-zA-Z0-9._-]{0,63}$/;

function fail(message) {
  throw new Error(message);
}

function parseTimestamp(value, label) {
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d{1,3})?Z$/.test(value)) {
    fail(`${label}: ожидается дата ISO 8601 в UTC, например 2026-12-11T09:30:00Z`);
  }
  const ms = Date.parse(value);
  if (!Number.isFinite(ms) || new Date(ms).toISOString() !== new Date(value).toISOString()) {
    fail(`${label}: некорректная дата`);
  }
  return ms;
}

function validateText(value, label, maxLength) {
  if (typeof value !== 'string') fail(`${label}: должно быть текстовое значение`);
  const text = value.trim();
  if (!text) fail(`${label}: значение не должно быть пустым`);
  if (text.length > maxLength) fail(`${label}: максимум ${maxLength} символов`);
  if (/[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]/u.test(text)) {
    fail(`${label}: управляющие символы запрещены`);
  }
  // Объявления намеренно ограничены обычным текстом: HTML и разметка не поддерживаются.
  if (/[<>]/u.test(text)) fail(`${label}: HTML/разметка не поддерживаются`);
  return text;
}

export function validateDocument(document) {
  if (!document || typeof document !== 'object' || Array.isArray(document)) {
    fail('Корень JSON должен быть объектом');
  }
  for (const key of Object.keys(document)) {
    if (!['schemaVersion', 'announcements'].includes(key)) {
      fail(`Неизвестное поле корня: ${key}`);
    }
  }
  if (document.schemaVersion !== 1) fail('schemaVersion должен быть равен 1');
  if (!Array.isArray(document.announcements)) fail('announcements должен быть массивом');

  const ids = new Set();
  for (const [index, item] of document.announcements.entries()) {
    const prefix = `announcements[${index}]`;
    if (!item || typeof item !== 'object' || Array.isArray(item)) {
      fail(`${prefix}: должно быть объектом`);
    }
    const allowedKeys = new Set(['id', 'title', 'body', 'startsAt', 'expiresAt']);
    for (const key of Object.keys(item)) {
      if (!allowedKeys.has(key)) fail(`${prefix}: неизвестное поле ${key}`);
    }
    if (typeof item.id !== 'string' || !ID_PATTERN.test(item.id)) {
      fail(`${prefix}.id: используйте 1–64 символа A–Z, a–z, цифры, точку, дефис или подчёркивание`);
    }
    if (ids.has(item.id)) fail(`${prefix}.id: дублируется значение ${item.id}`);
    ids.add(item.id);
    validateText(item.title, `${prefix}.title`, MAX_TITLE_LENGTH);
    validateText(item.body, `${prefix}.body`, MAX_BODY_LENGTH);
    const start = parseTimestamp(item.startsAt, `${prefix}.startsAt`);
    const end = parseTimestamp(item.expiresAt, `${prefix}.expiresAt`);
    if (end <= start) fail(`${prefix}.expiresAt должен быть позже startsAt`);
  }
  return document;
}

async function readDocument() {
  let text;
  try {
    text = await readFile(DATA_FILE, 'utf8');
  } catch (error) {
    if (error?.code === 'ENOENT') fail(`Файл не найден: ${DATA_FILE}`);
    throw error;
  }
  let document;
  try {
    document = JSON.parse(text);
  } catch (error) {
    fail(`Некорректный JSON: ${error.message}`);
  }
  return validateDocument(document);
}

function parseArgs(args) {
  const parsed = {};
  for (let i = 0; i < args.length; i += 1) {
    const key = args[i];
    if (!key.startsWith('--')) fail(`Неожиданный аргумент: ${key}`);
    const name = key.slice(2);
    if (!['id', 'title', 'body', 'starts-at', 'expires-at'].includes(name)) {
      fail(`Неизвестный параметр: ${key}`);
    }
    if (parsed[name] !== undefined) fail(`Параметр ${key} указан повторно`);
    const value = args[i + 1];
    if (!value || value.startsWith('--')) fail(`Для ${key} требуется значение`);
    parsed[name] = value;
    i += 1;
  }
  return parsed;
}

function printHelp() {
  console.log(`Локальный CLI объявлений (без публикации и сети)

Команды:
  node pwa/scripts/announcements.mjs validate
  node pwa/scripts/announcements.mjs create --title "..." --body "..." \
    --starts-at 2026-12-11T09:30:00Z --expires-at 2026-12-20T21:00:00Z [--id notice-2026-01]

create добавляет объявление в ${DATA_FILE}. Если --id опущен, генерируется случайный локальный ID.
Даты должны быть в UTC и в формате ISO 8601 с суффиксом Z. Команда только меняет локальный файл.`);
}

async function main(argv) {
  const [command, ...rest] = argv;
  if (!command || command === 'help' || command === '--help' || command === '-h') {
    printHelp();
    return;
  }
  if (command === 'validate') {
    if (rest.length) fail('Команда validate не принимает параметры');
    const document = await readDocument();
    console.log(`OK: ${document.announcements.length} объявлений; schemaVersion 1`);
    return;
  }
  if (command === 'create') {
    const options = parseArgs(rest);
    for (const key of ['title', 'body', 'starts-at', 'expires-at']) {
      if (!options[key]) fail(`Обязательный параметр --${key} не указан`);
    }
    const document = await readDocument();
    const entry = {
      id: options.id ?? randomUUID(),
      title: options.title,
      body: options.body,
      startsAt: options['starts-at'],
      expiresAt: options['expires-at'],
    };
    document.announcements.push(entry);
    validateDocument(document);
    await writeFile(DATA_FILE, `${JSON.stringify(document, null, 2)}\n`, { flag: 'w' });
    console.log(`Добавлено локально: ${entry.id}`);
    console.log('Файл не опубликован и сетевые запросы не выполнялись.');
    return;
  }
  fail(`Неизвестная команда: ${command}`);
}

main(process.argv.slice(2)).catch((error) => {
  console.error(`Ошибка: ${error.message}`);
  process.exitCode = 1;
});
