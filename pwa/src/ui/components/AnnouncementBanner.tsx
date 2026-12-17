import { useCallback, useEffect, useState } from 'react';
import { X } from 'lucide-react';
import { ANNOUNCEMENT_REFRESH_MS, noticeService, type Announcement } from '../../notifications/noticeService';
import { LinearSurface } from './LinearUi';

export function AnnouncementBanner() {
  const [announcements, setAnnouncements] = useState<Announcement[]>([]);

  const refresh = useCallback(async (force = false) => {
    setAnnouncements(await noticeService.activeAnnouncements(force));
  }, []);

  useEffect(() => {
    void refresh();
    const timer = window.setInterval(() => {
      if (document.visibilityState === 'visible') void refresh(true);
    }, ANNOUNCEMENT_REFRESH_MS);
    const onVisible = () => {
      if (document.visibilityState === 'visible') void refresh(true);
    };
    window.addEventListener('focus', onVisible);
    window.addEventListener('online', onVisible);
    document.addEventListener('visibilitychange', onVisible);
    return () => {
      window.clearInterval(timer);
      window.removeEventListener('focus', onVisible);
      window.removeEventListener('online', onVisible);
      document.removeEventListener('visibilitychange', onVisible);
    };
  }, [refresh]);

  if (!announcements.length) return null;
  return (
    <div
      aria-label="Объявления колледжа"
      style={{
        position: 'fixed',
        zIndex: 1000,
        top: 'max(10px, env(safe-area-inset-top))',
        left: '50%',
        transform: 'translateX(-50%)',
        width: 'min(560px, calc(100vw - 24px))',
        display: 'grid',
        gap: 8,
      }}
    >
      {announcements.map((announcement) => (
        <LinearSurface
          key={announcement.id}
          padding="12px 14px"
          style={{ borderLeft: '3px solid var(--accent)' }}
        >
          <div style={{ display: 'flex', alignItems: 'flex-start', gap: 12 }}>
            <div style={{ flex: 1, minWidth: 0 }}>
              <div style={{ fontSize: 13, fontWeight: 650 }}>{announcement.title}</div>
              <div style={{ marginTop: 4, fontSize: 12, color: 'var(--text-secondary)', whiteSpace: 'pre-wrap' }}>
                {announcement.body}
              </div>
            </div>
            <button
              type="button"
              className="btn-icon"
              aria-label="Закрыть объявление"
              onClick={() => {
                void noticeService.dismiss(announcement.id).then(() => refresh());
              }}
            >
              <X size={15} />
            </button>
          </div>
        </LinearSurface>
      ))}
    </div>
  );
}
