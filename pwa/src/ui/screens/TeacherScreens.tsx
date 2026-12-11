import { useCallback, useEffect, useMemo, useState, type ReactNode } from 'react';
import { ArrowLeft, RefreshCw, Search, UserRound, Users } from 'lucide-react';
import { AppConstants } from '../../core/constants';
import { ScheduleClient } from '../../core/scheduleClient';
import { nowInCollegeTzMs } from '../../core/tz';
import type { Lesson, TeacherRef } from '../../schedule/models';
import { ScheduleParser } from '../../schedule/scheduleParser';
import { appDb } from '../../storage/db';
import { LessonCard } from '../components/LessonCard';
import { LinearSurface } from '../components/LinearUi';

const TEACHER_DIRECTORY_KEY = 'teacher-directory-html:v1';
const SELECTED_TEACHER_NAME_KEY = 'teacher-selected-name:v1';
const SELECTED_TEACHER_LINK_KEY = 'teacher-selected-link:v1';

function PageFrame({ children }: { children: ReactNode }) {
  return <div style={{ minHeight: '100dvh', background: 'var(--bg)', color: 'var(--text-primary)' }}>{children}</div>;
}

export function RoleSelectionScreen({ onSelect }: { onSelect: (role: 'student' | 'teacher') => void }) {
  return (
    <PageFrame>
      <header className="linear-appbar"><div className="linear-appbar-inner"><h1 className="appbar-title">Выберите роль</h1></div></header>
      <div className="responsive-body" style={{ paddingTop: 24 }}>
        <LinearSurface margin="8px var(--margin-h, 16px)" padding="18px">
          <div style={{ fontSize: 14, fontWeight: 600 }}>Какое расписание открыть?</div>
          <div style={{ display: 'flex', flexWrap: 'wrap', gap: 10, marginTop: 14 }}>
            <button type="button" className="btn-filled" onClick={() => onSelect('student')}><Users size={15} /><span>Студент</span></button>
            <button type="button" className="btn-outlined" onClick={() => onSelect('teacher')}><UserRound size={15} /><span>Преподаватель</span></button>
          </div>
        </LinearSurface>
      </div>
    </PageFrame>
  );
}

export function TeacherFlow({ onChangeRole }: { onChangeRole: () => void }) {
  const client = useMemo(() => new ScheduleClient(), []);
  const [teachers, setTeachers] = useState<TeacherRef[]>([]);
  const [selected, setSelected] = useState<TeacherRef | null>(null);
  const [lessons, setLessons] = useState<Lesson[]>([]);
  const [query, setQuery] = useState('');
  const [loadingDirectory, setLoadingDirectory] = useState(true);
  const [loadingSchedule, setLoadingSchedule] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [nowMs, setNowMs] = useState(nowInCollegeTzMs());

  const loadDirectory = useCallback(async (force = false) => {
    setError(null);
    if (!force) {
      const cached = await appDb.getSyncValue(TEACHER_DIRECTORY_KEY);
      if (cached) {
        try {
          const parsed = ScheduleParser.parseTeacherList(cached);
          if (parsed.length) {
            setTeachers(parsed);
            setLoadingDirectory(false);
          }
        } catch { /* reload live below */ }
      }
    }
    try {
      const response = await client.get('/преподаватели.html');
      const html = response.body ?? '';
      const parsed = ScheduleParser.parseTeacherList(html);
      if (!parsed.length) throw new Error('Список преподавателей не найден на странице сайта.');
      await appDb.setSyncValue(TEACHER_DIRECTORY_KEY, html);
      const [savedName, savedLink] = await Promise.all([
        appDb.getSyncValue(SELECTED_TEACHER_NAME_KEY),
        appDb.getSyncValue(SELECTED_TEACHER_LINK_KEY),
      ]);
      const restored = parsed.find((teacher) => teacher.link === savedLink) ?? null;
      setTeachers(parsed);
      if (restored) setSelected(restored);
      else if (savedName && savedLink) {
        await Promise.all([appDb.setSyncValue(SELECTED_TEACHER_NAME_KEY, ''), appDb.setSyncValue(SELECTED_TEACHER_LINK_KEY, '')]);
      }
      setLoadingDirectory(false);
    } catch (cause) {
      setLoadingDirectory(false);
      if (!teachers.length) setError(cause instanceof Error ? cause.message : 'Не удалось загрузить список преподавателей.');
    }
  }, [client, teachers.length]);

  useEffect(() => { void loadDirectory(); }, [loadDirectory]);
  useEffect(() => {
    const timer = window.setInterval(() => setNowMs(nowInCollegeTzMs()), 30_000);
    return () => window.clearInterval(timer);
  }, []);

  useEffect(() => {
    if (!selected) { setLessons([]); return; }
    let cancelled = false;
    setLoadingSchedule(true);
    setError(null);
    const load = async () => {
      try {
        const url = new URL(selected.link ?? '', AppConstants.scheduleBaseUrl);
        const response = await client.get(`${url.pathname}${url.search}`);
        const parsed = ScheduleParser.parseTeacherPage(response.body ?? '');
        if (!cancelled) {
          setLessons(parsed);
          setLoadingSchedule(false);
        }
      } catch (cause) {
        if (!cancelled) {
          setError(cause instanceof Error ? cause.message : 'Не удалось загрузить расписание преподавателя.');
          setLoadingSchedule(false);
        }
      }
    };
    void load();
    return () => { cancelled = true; };
  }, [client, selected]);

  const filteredTeachers = teachers.filter((teacher) => teacher.name.toLocaleLowerCase('ru').includes(query.trim().toLocaleLowerCase('ru')));
  const groupedLessons = useMemo(() => {
    const groups = new Map<string, Lesson[]>();
    for (const lesson of [...lessons].sort((a, b) => a.startMs - b.startMs)) {
      const list = groups.get(lesson.dayKey) ?? [];
      list.push(lesson);
      groups.set(lesson.dayKey, list);
    }
    return [...groups.entries()];
  }, [lessons]);

  async function chooseTeacher(teacher: TeacherRef) {
    await Promise.all([
      appDb.setSyncValue(SELECTED_TEACHER_NAME_KEY, teacher.name),
      appDb.setSyncValue(SELECTED_TEACHER_LINK_KEY, teacher.link ?? ''),
    ]);
    setSelected(teacher);
  }

  async function chooseAnotherTeacher() {
    await Promise.all([
      appDb.setSyncValue(SELECTED_TEACHER_NAME_KEY, ''),
      appDb.setSyncValue(SELECTED_TEACHER_LINK_KEY, ''),
    ]);
    setSelected(null);
    setError(null);
  }

  if (loadingDirectory && !teachers.length) {
    return <PageFrame><div style={{ padding: 56, display: 'grid', placeItems: 'center' }}><span className="spinner" /></div></PageFrame>;
  }

  if (!selected) {
    return (
      <PageFrame>
        <header className="linear-appbar"><div className="linear-appbar-inner">
          <button type="button" className="icon-btn" aria-label="Назад к выбору роли" onClick={onChangeRole}><ArrowLeft size={17} /></button>
          <h1 className="appbar-title">Преподаватель</h1>
          <button type="button" className="icon-btn" aria-label="Обновить список преподавателей" onClick={() => void loadDirectory(true)}><RefreshCw size={15} /></button>
        </div></header>
        <div className="responsive-body wide">
          <label style={{ display: 'flex', gap: 8, alignItems: 'center', margin: '12px var(--margin-h, 16px)' }}>
            <Search size={15} />
            <input className="linear-input" aria-label="Поиск преподавателя" placeholder="Поиск преподавателя…" value={query} onChange={(event) => setQuery(event.target.value)} />
          </label>
          {error && !teachers.length && <LinearSurface margin="8px var(--margin-h, 16px)" padding="16px"><div role="alert">{error}</div><button className="btn-outlined" type="button" onClick={() => void loadDirectory(true)}>Повторить</button></LinearSurface>}
          {filteredTeachers.map((teacher) => <button key={teacher.link} type="button" className="teacher-choice" onClick={() => void chooseTeacher(teacher)}>{teacher.name}</button>)}
          {!filteredTeachers.length && teachers.length > 0 && <p style={{ textAlign: 'center', color: 'var(--text-secondary)' }}>Преподаватели не найдены.</p>}
        </div>
      </PageFrame>
    );
  }

  return (
    <PageFrame>
      <header className="linear-appbar"><div className="linear-appbar-inner">
        <button type="button" className="icon-btn" aria-label="Сменить преподавателя" onClick={() => void chooseAnotherTeacher()}><ArrowLeft size={17} /></button>
        <h1 className="appbar-title">{selected.name}</h1>
        <button type="button" className="btn-text" onClick={onChangeRole}>Сменить роль</button>
      </div></header>
      <div className="screen-scroll">
        {loadingSchedule && <div style={{ padding: 36, display: 'grid', placeItems: 'center' }}><span className="spinner" /></div>}
        {error && <LinearSurface margin="12px var(--margin-h, 16px)" padding="14px"><div role="alert">{error}</div><button type="button" className="btn-outlined" onClick={() => { const current = selected; setSelected(null); window.setTimeout(() => setSelected(current), 0); }}>Повторить</button></LinearSurface>}
        {!loadingSchedule && !error && !lessons.length && <div style={{ padding: 36, textAlign: 'center', color: 'var(--text-secondary)' }}>Расписание для этого преподавателя пока пусто.</div>}
        {groupedLessons.map(([dayKey, dayLessons]) => {
          const date = new Date(`${dayKey}T12:00:00+07:00`);
          const label = new Intl.DateTimeFormat('ru-RU', { weekday: 'long', day: 'numeric', month: 'long', timeZone: 'Asia/Novosibirsk' }).format(date);
          return <section key={dayKey}><h2 style={{ margin: '16px var(--margin-h, 16px) 6px', fontSize: 12, color: 'var(--text-secondary)', textTransform: 'capitalize' }}>{label}</h2>{dayLessons.map((lesson) => <LessonCard key={`${lesson.startMs}-${lesson.subject}-${lesson.groupName}`} lesson={lesson} nowMs={nowMs} />)}</section>;
        })}
      </div>
    </PageFrame>
  );
}
