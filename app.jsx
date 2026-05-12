/* eslint-disable */
// NFC Alarm — interactive prototype implementation
// Mirrors the design's interactive flow: list → editor / tags / programming /
// active alarm → scan / wrong-tag / escape confirm / escape countdown /
// confession → home. Also: settings, history.

const { useState, useEffect, useRef } = React;

// ─────────────────────────────────────────────────────────────
// Icons
// ─────────────────────────────────────────────────────────────
const Icons = {
  Plus: ({ s = 18, c = 'currentColor' }) => (
    <svg width={s} height={s} viewBox="0 0 24 24" fill="none">
      <path d="M12 5v14M5 12h14" stroke={c} strokeWidth="2.2" strokeLinecap="round"/>
    </svg>
  ),
  Clock: ({ s = 20, c = 'currentColor' }) => (
    <svg width={s} height={s} viewBox="0 0 24 24" fill="none">
      <circle cx="12" cy="12" r="9" stroke={c} strokeWidth="1.8"/>
      <path d="M12 7v5l3 2" stroke={c} strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round"/>
    </svg>
  ),
  Tag: ({ s = 20, c = 'currentColor' }) => (
    <svg width={s} height={s} viewBox="0 0 24 24" fill="none">
      <path d="M12.5 2H4v8.5L13.5 20l8-8L12.5 2z" stroke={c} strokeWidth="1.7" strokeLinejoin="round"/>
      <circle cx="8" cy="6.5" r="1.4" fill={c}/>
    </svg>
  ),
  Hist: ({ s = 20, c = 'currentColor' }) => (
    <svg width={s} height={s} viewBox="0 0 24 24" fill="none">
      <path d="M3 12a9 9 0 1 0 3-6.7" stroke={c} strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round"/>
      <path d="M3 4v4h4" stroke={c} strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round"/>
      <path d="M12 7v5l3 2" stroke={c} strokeWidth="1.7" strokeLinecap="round"/>
    </svg>
  ),
  Nfc: ({ s = 56, c = 'currentColor' }) => (
    <svg width={s} height={s} viewBox="0 0 64 64" fill="none">
      <path d="M14 12c10 6 10 34 0 40" stroke={c} strokeWidth="3" strokeLinecap="round"/>
      <path d="M24 16c7 5 7 26 0 32" stroke={c} strokeWidth="3" strokeLinecap="round"/>
      <path d="M34 22c4 3 4 16 0 20" stroke={c} strokeWidth="3" strokeLinecap="round"/>
      <circle cx="46" cy="32" r="3.2" fill={c}/>
    </svg>
  ),
  Chev: ({ s = 14, c = 'currentColor', dir = 'right' }) => (
    <svg width={s} height={s} viewBox="0 0 24 24" fill="none" style={{ transform: dir === 'left' ? 'rotate(180deg)' : 'none' }}>
      <path d="M9 6l6 6-6 6" stroke={c} strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"/>
    </svg>
  ),
  Close: ({ s = 18, c = 'currentColor' }) => (
    <svg width={s} height={s} viewBox="0 0 24 24" fill="none">
      <path d="M6 6l12 12M18 6L6 18" stroke={c} strokeWidth="2.2" strokeLinecap="round"/>
    </svg>
  ),
  Check: ({ s = 22, c = 'currentColor' }) => (
    <svg width={s} height={s} viewBox="0 0 24 24" fill="none">
      <path d="M5 12l5 5L20 7" stroke={c} strokeWidth="2.4" strokeLinecap="round" strokeLinejoin="round"/>
    </svg>
  ),
  Warn: ({ s = 18, c = 'currentColor' }) => (
    <svg width={s} height={s} viewBox="0 0 24 24" fill="none">
      <path d="M12 3l10 18H2L12 3z" stroke={c} strokeWidth="1.8" strokeLinejoin="round"/>
      <path d="M12 10v5M12 18v.5" stroke={c} strokeWidth="2" strokeLinecap="round"/>
    </svg>
  ),
  Search: ({ s = 20, c = 'currentColor' }) => (
    <svg width={s} height={s} viewBox="0 0 24 24" fill="none">
      <circle cx="11" cy="11" r="6.5" stroke={c} strokeWidth="1.8"/>
      <path d="M20 20l-4-4" stroke={c} strokeWidth="1.8" strokeLinecap="round"/>
    </svg>
  ),
  Trash: ({ s = 18, c = 'currentColor' }) => (
    <svg width={s} height={s} viewBox="0 0 24 24" fill="none">
      <path d="M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13" stroke={c} strokeWidth="1.7" strokeLinecap="round" strokeLinejoin="round"/>
    </svg>
  ),
};

// ─────────────────────────────────────────────────────────────
// iOS device frame (minimal — dynamic island + status bar + home indicator)
// ─────────────────────────────────────────────────────────────
function IOSDevice({ children, width = 390, height = 824, dark = false }) {
  const c = dark ? '#fff' : '#000';
  return (
    <div className={'ios-device' + (dark ? ' dark' : '')} style={{ width, height }}>
      <div className="island"/>
      <div className="status-bar">
        <div className="status-time" style={{ color: c }}>9:41</div>
        <div className="status-icons">
          <svg width="19" height="12" viewBox="0 0 19 12">
            <rect x="0" y="7.5" width="3.2" height="4.5" rx="0.7" fill={c}/>
            <rect x="4.8" y="5" width="3.2" height="7" rx="0.7" fill={c}/>
            <rect x="9.6" y="2.5" width="3.2" height="9.5" rx="0.7" fill={c}/>
            <rect x="14.4" y="0" width="3.2" height="12" rx="0.7" fill={c}/>
          </svg>
          <svg width="17" height="12" viewBox="0 0 17 12">
            <path d="M8.5 3.2C10.8 3.2 12.9 4.1 14.4 5.6L15.5 4.5C13.7 2.7 11.2 1.5 8.5 1.5C5.8 1.5 3.3 2.7 1.5 4.5L2.6 5.6C4.1 4.1 6.2 3.2 8.5 3.2Z" fill={c}/>
            <path d="M8.5 6.8C9.9 6.8 11.1 7.3 12 8.2L13.1 7.1C11.8 5.9 10.2 5.1 8.5 5.1C6.8 5.1 5.2 5.9 3.9 7.1L5 8.2C5.9 7.3 7.1 6.8 8.5 6.8Z" fill={c}/>
            <circle cx="8.5" cy="10.5" r="1.5" fill={c}/>
          </svg>
          <svg width="27" height="13" viewBox="0 0 27 13">
            <rect x="0.5" y="0.5" width="23" height="12" rx="3.5" stroke={c} strokeOpacity="0.35" fill="none"/>
            <rect x="2" y="2" width="20" height="9" rx="2" fill={c}/>
            <path d="M25 4.5V8.5C25.8 8.2 26.5 7.2 26.5 6.5C26.5 5.8 25.8 4.8 25 4.5Z" fill={c} fillOpacity="0.4"/>
          </svg>
        </div>
      </div>
      <div className="ab">{children}</div>
      <div className="home-indicator"><div/></div>
    </div>
  );
}

// ─────────────────────────────────────────────────────────────
// Reusable bits
// ─────────────────────────────────────────────────────────────
const TileColors = ['#2b2a27','#4a4641','#8a8780','#1a1a1c','#363432','#5c5852'];

function TagAvatars({ tags = ['Bathroom','Fridge','Hallway','Desk','Door'] }) {
  return (
    <div className="icon-stack">
      {tags.slice(0,5).map((t,i) => (
        <div key={i} className="ic" style={{
          background: `linear-gradient(135deg, ${TileColors[i % TileColors.length]} 0%, ${TileColors[(i+2) % TileColors.length]} 100%)`,
        }} title={t}/>
      ))}
    </div>
  );
}

function Topbar({ onPlus, plusDark = false, right = null }) {
  return (
    <div className="topbar">
      <TagAvatars/>
      {right !== null ? right : (
        <button className={'fab' + (plusDark ? ' dark' : '')} onClick={onPlus} aria-label="Add">
          <Icons.Plus s={20}/>
        </button>
      )}
    </div>
  );
}

function BottomNav({ active = 'home', onNav }) {
  const items = [
    { id: 'search', icon: <Icons.Search s={20}/> },
    { id: 'home',   icon: <Icons.Clock s={22}/> },
    { id: 'tags',   icon: <Icons.Tag s={20}/> },
    { id: 'hist',   icon: <Icons.Hist s={20}/> },
  ];
  return (
    <div className="bottomnav">
      {items.map(it => (
        <button key={it.id}
          className={'navbtn' + (it.id === active ? ' active' : '')}
          onClick={() => onNav && onNav(it.id)}
          aria-label={it.id}>
          {it.icon}
        </button>
      ))}
    </div>
  );
}

function Toggle({ on, onClick }) {
  return (
    <button className={'toggle' + (on ? ' on' : '')} onClick={onClick} aria-pressed={on}>
      <div className="knob"/>
    </button>
  );
}

function DayPills({ active = [], dark = false }) {
  const labels = ['S','M','T','W','T','F','S'];
  return (
    <div className="daypills">
      {labels.map((l,i) => (
        <div key={i} className={'d' + (active.includes(i) ? ' on' : '')}>{l}</div>
      ))}
    </div>
  );
}

function daysArr(d) {
  if (d === 'daily') return [0,1,2,3,4,5,6];
  if (d === 'weekdays') return [1,2,3,4,5];
  if (d === 'weekend') return [0,6];
  if (Array.isArray(d)) return d;
  return [];
}

function daysLabel(d) {
  if (d === 'once') return 'Once';
  if (d === 'daily') return 'Every day';
  if (d === 'weekdays') return 'Weekdays';
  return 'Custom';
}

const DEFAULT_ALARMS = [
  { time: '06:47', label: 'Wake up',     days: 'weekdays', on: true,  tags: ['Bathroom'], accent: 'dark' },
  { time: '07:30', label: 'Standup',     days: 'weekdays', on: true,  tags: ['Fridge','Hallway'] },
  { time: '08:15', label: 'Gym',         days: [2,4,6],    on: false, tags: ['Front door'] },
  { time: '13:00', label: 'Power nap',   days: 'once',     on: false, missingTag: true },
];

const DEFAULT_TAGS = [
  { name: 'Bathroom mirror', uses: 142, last: 'today' },
  { name: 'Fridge',          uses: 38,  last: 'Tue'   },
  { name: 'Hallway light',   uses: 11,  last: 'last week' },
  { name: 'Front door',      uses: 4,   last: '2 weeks ago' },
];

// ─────────────────────────────────────────────────────────────
// Screens
// ─────────────────────────────────────────────────────────────
function HomeScreen({ alarms, onToggle, onPlus, onSimulate, onNav }) {
  return (
    <div className="app">
      <Topbar onPlus={onPlus}/>
      <div className="h1">
        Alarms
        <span style={{ color: 'var(--muted-2)', fontWeight: 700, marginLeft: 8 }}>{alarms.length || ''}</span>
      </div>
      <div className="scroll pad-bottom">
        <div style={{ padding: '0 4px 10px' }}>
          <button onClick={onSimulate} className="tlink"
            style={{ padding: 0, color: 'var(--accent)', fontWeight: 700, fontSize: 12, letterSpacing: '0.06em', textTransform: 'uppercase' }}>
            ▶ Simulate the next alarm firing
          </button>
        </div>
        {alarms.length === 0 && (
          <div style={{ padding: '60px 20px', textAlign: 'center' }}>
            <div style={{ width: 64, height: 64, borderRadius: 999, background: 'var(--card)', display:'flex', alignItems:'center', justifyContent:'center', margin: '0 auto 18px', color: 'var(--muted)' }}>
              <Icons.Clock s={26}/>
            </div>
            <div style={{ fontSize: 18, fontWeight: 700, letterSpacing: '-0.02em' }}>No alarms yet</div>
            <div style={{ fontSize: 14, color: 'var(--muted)', marginTop: 6, lineHeight: 1.5 }}>
              Tap + to schedule the first one.<br/>You'll need an NFC tag to dismiss it.
            </div>
          </div>
        )}
        {alarms.map((a, i) => (
          <div key={i}
            className={'alarm-card' + (a.accent === 'dark' ? ' dark' : '')}
            onClick={(e) => { if (e.target.closest('.toggle')) return; onSimulate(); }}
            style={{ cursor: 'pointer' }}>
            <div className="col gap-6">
              <div className="row gap-10" style={{ alignItems: 'baseline' }}>
                <div className="time num">{a.time}</div>
                <div className="meta" style={{ fontSize: 12 }}>{daysLabel(a.days)}</div>
              </div>
              <div className="label">{a.label}</div>
              <div className="row gap-8" style={{ marginTop: 4, flexWrap: 'wrap' }}>
                <DayPills active={daysArr(a.days)} dark={a.accent === 'dark'}/>
                {a.missingTag
                  ? <div className="chip warn"><Icons.Warn s={11}/> No tag</div>
                  : (a.tags || []).map((t,j) => <div key={j} className="chip">{t}</div>)
                }
              </div>
            </div>
            <div onClick={(e) => e.stopPropagation()}>
              <Toggle on={a.on} onClick={() => onToggle(i)}/>
            </div>
          </div>
        ))}
      </div>
      <BottomNav active="home" onNav={onNav}/>
    </div>
  );
}

function EditorScreen({ onClose, onSave }) {
  const [days, setDays] = useState([1,2,3,4,5]);
  const toggleDay = (i) => setDays(d => d.includes(i) ? d.filter(x => x !== i) : [...d, i].sort());
  return (
    <div className="app">
      <div className="row between" style={{ padding: '64px 22px 14px' }}>
        <button className="tlink" onClick={onClose}>Cancel</button>
        <div className="eyebrow">Edit alarm</div>
        <button className="tlink" style={{ color: 'var(--ink)', fontWeight: 700 }} onClick={onSave}>Save</button>
      </div>
      <div className="scroll pad-bottom" style={{ paddingTop: 4 }}>
        <div className="wheel">
          <div className="col-w">
            <div className="ghost num">05</div>
            <div className="now num">06</div>
            <div className="ghost num">07</div>
          </div>
          <div className="sep">:</div>
          <div className="col-w">
            <div className="ghost num">46</div>
            <div className="now num">47</div>
            <div className="ghost num">48</div>
          </div>
        </div>
        <div className="field" style={{ marginBottom: 10 }}>
          <div className="k">Label</div>
          <input defaultValue="Wake up" placeholder="Wake up"/>
        </div>
        <div className="field" style={{ marginBottom: 10 }}>
          <div className="k" style={{ marginBottom: 10 }}>Repeat</div>
          <div className="row gap-6">
            {['S','M','T','W','T','F','S'].map((l,i) => (
              <div key={i} className={'day-toggle' + (days.includes(i) ? ' on' : '')} onClick={() => toggleDay(i)}>{l}</div>
            ))}
          </div>
        </div>
        <div className="field row between" style={{ marginBottom: 10 }}>
          <div>
            <div className="k">Sound</div>
            <div className="v">Marimba</div>
          </div>
          <Icons.Chev c="var(--muted)"/>
        </div>
        <div className="field" style={{ marginBottom: 10 }}>
          <div className="row between" style={{ marginBottom: 10 }}>
            <div className="k">Dismiss tags</div>
            <div className="row gap-4" style={{ fontSize: 11.5, color: 'var(--muted)', fontWeight: 600 }}>
              Edit <Icons.Chev s={12} c="var(--muted)"/>
            </div>
          </div>
          <div className="row gap-6" style={{ flexWrap: 'wrap' }}>
            <div className="chip active">Bathroom mirror</div>
            <div className="chip">Fridge</div>
            <div className="chip" style={{ background: 'transparent', border: '1px dashed var(--line)', color: 'var(--muted)' }}>+ Add</div>
          </div>
        </div>
        <div className="field row between" style={{ marginBottom: 10, alignItems: 'center' }}>
          <div>
            <div className="v" style={{ marginTop: 0 }}>Snooze</div>
            <div style={{ fontSize: 12, color: 'var(--muted)', marginTop: 2, lineHeight: 1.4, maxWidth: 220 }}>
              Off by default. Defeats the point.
            </div>
          </div>
          <Toggle on={false} onClick={() => {}}/>
        </div>
        <button className="tlink red" style={{ width: '100%', textAlign: 'center', marginTop: 18, fontWeight: 700 }} onClick={onClose}>
          Delete alarm
        </button>
      </div>
    </div>
  );
}

function TagsScreen({ onAdd, onNav }) {
  return (
    <div className="app">
      <Topbar plusDark onPlus={onAdd}/>
      <div className="h1">Tags</div>
      <div className="scroll pad-bottom">
        {DEFAULT_TAGS.map((t,i) => (
          <div key={i} className="alarm-card" style={{ padding: '14px 18px', cursor: 'pointer' }}>
            <div className="col gap-6">
              <div style={{ fontSize: 17, fontWeight: 600, letterSpacing: '-0.01em' }}>{t.name}</div>
              <div className="row gap-8" style={{ fontSize: 12, color: 'var(--muted)' }}>
                <span>{t.uses} dismissals</span>
                <span style={{ width: 3, height: 3, background: 'var(--muted-2)', borderRadius: 99 }}/>
                <span>Last used {t.last}</span>
              </div>
            </div>
            <Icons.Chev c="var(--muted-2)"/>
          </div>
        ))}
        <button className="tlink" style={{ display: 'block', textAlign: 'center', width: '100%', marginTop: 18 }}>
          How does this work?
        </button>
      </div>
      <BottomNav active="tags" onNav={onNav}/>
    </div>
  );
}

function ProgramStep1({ onBack, onNext }) {
  return (
    <div className="app">
      <div className="row between" style={{ padding: '64px 22px 14px' }}>
        <button className="fab" onClick={onBack}><Icons.Close s={18}/></button>
        <div className="eyebrow">Step 1 of 3</div>
        <div style={{ width: 44 }}/>
      </div>
      <div className="scroll" style={{ paddingTop: 24 }}>
        <div className="display" style={{ fontSize: 44, lineHeight: 1.05, padding: '0 24px' }}>
          Grab a blank<br/>NFC tag.
        </div>
        <div style={{ padding: '18px 26px 0', fontSize: 15, color: 'var(--muted)', lineHeight: 1.55, maxWidth: 320 }}>
          NTAG215 stickers work best. About $0.50 each on Amazon, sold in packs of 10.
        </div>
        <div style={{ margin: '28px 16px 0' }}>
          <div className="field row between">
            <div className="row gap-12">
              <div style={{ width: 36, height: 36, borderRadius: 10, background: 'var(--ink)', color: 'var(--bg)', display:'flex', alignItems:'center', justifyContent:'center' }}>
                <Icons.Tag s={16}/>
              </div>
              <div>
                <div style={{ fontSize: 14, fontWeight: 600 }}>What is NFC?</div>
                <div style={{ fontSize: 12, color: 'var(--muted)' }}>1-minute explainer</div>
              </div>
            </div>
            <Icons.Chev c="var(--muted)"/>
          </div>
        </div>
      </div>
      <div style={{ padding: '0 22px 36px' }}>
        <button className="btn" onClick={onNext}>Continue</button>
      </div>
    </div>
  );
}

function ProgramStep2({ onBack, onScanned }) {
  useEffect(() => {
    const id = setTimeout(onScanned, 2400);
    return () => clearTimeout(id);
  }, [onScanned]);
  return (
    <div className="app">
      <div className="row between" style={{ padding: '64px 22px 14px' }}>
        <button className="fab" onClick={onBack}><Icons.Chev dir="left" s={16}/></button>
        <div className="eyebrow">Step 2 of 3</div>
        <div style={{ width: 44 }}/>
      </div>
      <div className="scroll" style={{ display:'flex', flexDirection:'column', alignItems:'center', paddingTop: 30 }}>
        <div className="display" style={{ fontSize: 32, lineHeight: 1.1, textAlign:'center', padding:'0 36px' }}>
          Hold the tag near<br/>the top of your iPhone.
        </div>
        <div style={{ padding: '14px 40px 0', fontSize: 14, color: 'var(--muted)', lineHeight: 1.5, textAlign:'center', maxWidth: 320 }}>
          iOS will draw its own scanner sheet. Keep the tag steady until it beeps.
        </div>
        <div style={{ marginTop: 42 }}>
          <div className="tag-pulse">
            <div className="ring"/><div className="ring d2"/><div className="ring d3"/>
            <div className="core"><Icons.Nfc s={56}/></div>
          </div>
        </div>
      </div>
      <div style={{ padding: '0 22px 36px' }}>
        <button className="btn" onClick={onScanned}>Hold tag to scan</button>
      </div>
    </div>
  );
}

function ProgramStep3({ onSave }) {
  return (
    <div className="app">
      <div className="row between" style={{ padding: '64px 22px 14px' }}>
        <div className="fab" style={{ background: 'var(--ink)', color: 'var(--bg)' }}><Icons.Check s={16}/></div>
        <div className="eyebrow">Step 3 of 3</div>
        <div style={{ width: 44 }}/>
      </div>
      <div className="scroll" style={{ paddingTop: 30 }}>
        <div className="display" style={{ fontSize: 44, lineHeight: 1.05, padding: '0 24px' }}>
          Tag written.<br/>
          <span style={{ color: 'var(--muted-2)' }}>Name it.</span>
        </div>
        <div style={{ padding: '18px 26px 0', fontSize: 14, color: 'var(--muted)', lineHeight: 1.5 }}>
          Pick a name that tells you where it is. You'll see this in the alarm editor.
        </div>
        <div style={{ margin: '28px 16px 0' }}>
          <div className="field">
            <div className="k">Nickname</div>
            <input autoFocus defaultValue="Bathroom mirror"/>
          </div>
        </div>
        <div style={{ padding: '14px 22px', fontSize: 12, color: 'var(--muted)' }}>
          Tag ID · <span style={{ fontFamily: 'monospace', color: 'var(--ink-2)' }}>04:7A:B3:9C:E2:18:80</span>
        </div>
      </div>
      <div style={{ padding: '0 22px 36px' }}>
        <button className="btn" onClick={onSave}>Save tag</button>
      </div>
    </div>
  );
}

function ActiveAlarmScreen({ elapsed, escapeEnabled, wrongFlash, onScanRight, onScanWrong, onEscape, dimmed }) {
  return (
    <div className="app alarm" style={{ background: wrongFlash ? '#3a0e0a' : '#0B0B0C' }}>
      <div style={{ padding: '64px 24px 0' }}>
        <div className="row between" style={{ alignItems: 'baseline' }}>
          <div>
            <div style={{ fontSize: 12, color: 'rgba(255,255,255,0.45)', textTransform: 'uppercase', letterSpacing: '0.1em', fontWeight: 600 }}>Wake up</div>
            <div className="display num" style={{ fontSize: 56, color: '#fff', marginTop: 6 }}>6:47 AM</div>
          </div>
          <div style={{
            padding: '6px 12px', borderRadius: 999,
            background: wrongFlash ? 'var(--accent)' : 'rgba(233,75,60,0.16)',
            color: wrongFlash ? '#fff' : 'var(--accent)',
            fontSize: 11, fontWeight: 700, letterSpacing: '0.06em', textTransform: 'uppercase'
          }}>{wrongFlash ? 'Wrong tag' : 'Ringing'}</div>
        </div>
      </div>
      <div style={{ marginTop: 56, marginBottom: 24 }}>
        <div className="nfc-ring">
          <div className="pulse"/><div className="pulse d2"/><div className="pulse d3"/>
          <div className="core" style={{
            background: wrongFlash ? '#fff' : 'var(--accent)',
            color: wrongFlash ? 'var(--accent)' : '#fff'
          }}>
            <Icons.Nfc s={64}/>
          </div>
        </div>
      </div>
      <div style={{ textAlign:'center', padding: '0 32px', color: 'rgba(255,255,255,0.7)', fontSize: 17, fontWeight: 500 }}>
        {wrongFlash ? "That isn't the right tag." : 'Scan your tag to stop the alarm.'}
      </div>
      <div style={{ flex: 1 }}/>
      <div style={{ textAlign: 'center', padding: '0 0 18px' }}>
        <div style={{ fontSize: 12, color: 'rgba(255,255,255,0.4)', fontWeight: 600, letterSpacing: '0.08em', textTransform: 'uppercase' }}>Ringing for</div>
        <div className="display num" style={{ fontSize: 32, color: '#fff', marginTop: 2 }}>{elapsed}</div>
      </div>
      <div style={{ padding: '0 22px 36px' }} className="col gap-10">
        <button className="btn red" onClick={onScanRight} disabled={dimmed}>
          <Icons.Nfc s={20} c="#fff"/><span style={{ marginLeft: 10 }}>Scan tag</span>
        </button>
        <div className="row gap-10">
          <button className="tlink" style={{ flex: 1 }} onClick={onScanWrong} disabled={dimmed}>Try a wrong tag</button>
          <button
            className={'tlink' + (escapeEnabled ? '' : ' disabled')}
            style={{ flex: 1, textAlign: 'right' }}
            onClick={escapeEnabled ? onEscape : undefined}>
            I can't find my tag
          </button>
        </div>
      </div>
    </div>
  );
}

function ConfirmOverlay({ onCancel, onConfirm }) {
  return (
    <>
      <div style={{ position: 'absolute', inset: 0, background: 'rgba(0,0,0,0.55)', zIndex: 35 }} onClick={onCancel}/>
      <div className="sheet" style={{ background: '#1a1a1c', color: '#f2f2f2' }}>
        <div className="grabber" style={{ background: 'rgba(255,255,255,0.25)' }}/>
        <h2 style={{ color: '#fff' }}>Start escape timer?</h2>
        <p style={{ color: 'rgba(255,255,255,0.6)' }}>
          The alarm will get louder over the next 5 minutes. You can scan your tag any time to stop it. This will be logged in your history.
        </p>
        <div className="col gap-10">
          <button className="btn red" onClick={onConfirm}>Start 5-minute escape</button>
          <button className="btn" style={{ background: 'rgba(255,255,255,0.08)', color: '#f2f2f2' }} onClick={onCancel}>Cancel</button>
        </div>
      </div>
    </>
  );
}

function EscapeScreen({ remaining, onScan }) {
  return (
    <div className="app alarm">
      <div style={{ padding: '64px 24px 0' }}>
        <div className="row between" style={{ alignItems: 'baseline' }}>
          <div>
            <div style={{ fontSize: 12, color: 'rgba(255,255,255,0.45)', textTransform: 'uppercase', letterSpacing: '0.1em', fontWeight: 600 }}>Wake up</div>
            <div className="display num" style={{ fontSize: 56, color: '#fff', marginTop: 6 }}>6:50 AM</div>
          </div>
          <div style={{
            padding: '6px 12px', borderRadius: 999, background: 'var(--accent)', color: '#fff',
            fontSize: 11, fontWeight: 700, letterSpacing: '0.06em', textTransform: 'uppercase'
          }}>Escalating</div>
        </div>
      </div>
      <div style={{ flex: 1, display: 'flex', flexDirection: 'column', justifyContent: 'center', alignItems: 'center' }}>
        <div style={{ fontSize: 11, color: 'rgba(255,255,255,0.55)', fontWeight: 700, letterSpacing: '0.14em', textTransform: 'uppercase', marginBottom: 6 }}>
          Alarm escalating in
        </div>
        <div className="display num" style={{ fontSize: 140, lineHeight: 0.9, color: 'var(--accent)', letterSpacing: '-0.06em' }}>{remaining}</div>
        <div style={{ fontSize: 14, color: 'rgba(255,255,255,0.5)', marginTop: 14, padding: '0 40px', textAlign: 'center', lineHeight: 1.5 }}>
          Audio is getting louder.<br/>You can still scan to bail.
        </div>
      </div>
      <div style={{ padding: '0 22px 36px' }}>
        <button className="btn red" onClick={onScan}>
          <Icons.Nfc s={20} c="#fff"/><span style={{ marginLeft: 10 }}>Scan tag</span>
        </button>
      </div>
    </div>
  );
}

function ConfessionScreen({ onOk }) {
  return (
    <div className="app" style={{ background: '#0B0B0C', color: '#F2F2F2' }}>
      <div style={{ padding: '100px 28px 0' }}>
        <div style={{ fontSize: 11, color: 'rgba(255,255,255,0.45)', fontWeight: 700, letterSpacing: '0.14em', textTransform: 'uppercase' }}>
          Escape used
        </div>
        <div className="display" style={{ fontSize: 180, lineHeight: 0.85, color: 'var(--accent)', letterSpacing: '-0.06em', fontWeight: 900, marginTop: 12 }}>
          #3
        </div>
        <div style={{ fontSize: 22, fontWeight: 600, color: '#fff', marginTop: 8, letterSpacing: '-0.02em', lineHeight: 1.25 }}>
          You gave up. This is<br/>your third escape this week.
        </div>
        <div style={{ marginTop: 36, display:'grid', gridTemplateColumns:'1fr 1fr', gap: 14 }}>
          <Stat label="Avg. dismiss this month" value="3:42"/>
          <Stat label="Escapes this month" value="11"/>
        </div>
        <div style={{ marginTop: 36, color: 'rgba(255,255,255,0.5)', fontSize: 13, lineHeight: 1.55 }}>
          Logged at 6:53 AM, 5 min after the alarm fired. Alarm: "Wake up".
        </div>
      </div>
      <div style={{ flex: 1 }}/>
      <div style={{ padding: '0 22px 36px' }}>
        <button className="btn" style={{ background: '#f2f2f2', color: '#0B0B0C' }} onClick={onOk}>OK</button>
      </div>
    </div>
  );
}

function Stat({ label, value }) {
  return (
    <div style={{ background: 'rgba(255,255,255,0.05)', borderRadius: 14, padding: '14px 16px' }}>
      <div style={{ fontSize: 10.5, color: 'rgba(255,255,255,0.45)', fontWeight: 700, letterSpacing: '0.08em', textTransform: 'uppercase' }}>{label}</div>
      <div className="display num" style={{ fontSize: 28, color: '#fff', marginTop: 6, letterSpacing: '-0.03em' }}>{value}</div>
    </div>
  );
}

function SummaryStat({ label, value, tone }) {
  return (
    <div>
      <div style={{ fontSize: 10.5, color: 'var(--muted)', fontWeight: 700, letterSpacing: '0.08em', textTransform: 'uppercase' }}>{label}</div>
      <div className="display num" style={{ fontSize: 28, marginTop: 4, color: tone === 'red' ? 'var(--accent)' : 'var(--ink)' }}>{value}</div>
    </div>
  );
}

function HistoryScreen({ onNav }) {
  const days = [
    { date: 'Today',        rows: [{ name: 'Wake up', method: 'Bathroom mirror', dur: '0:38', escape: false }] },
    { date: 'Yesterday',    rows: [
      { name: 'Wake up', method: 'Escape hatch',    dur: '5:00', escape: true },
      { name: 'Standup', method: 'Fridge',          dur: '0:12', escape: false },
    ]},
    { date: 'Mon · May 11', rows: [{ name: 'Wake up', method: 'Bathroom mirror', dur: '1:08', escape: false }] },
    { date: 'Sun · May 10', rows: [
      { name: 'Wake up',   method: 'Escape hatch',    dur: '5:00', escape: true },
      { name: 'Wind down', method: 'Bathroom mirror', dur: '0:21', escape: false },
    ]},
  ];
  return (
    <div className="app">
      <Topbar plusDark right={<div style={{ width: 44 }}/>}/>
      <div className="h1">History</div>
      <div className="scroll pad-bottom">
        <div className="card" style={{ padding: '18px 18px 16px', marginBottom: 14 }}>
          <div className="row between" style={{ alignItems: 'baseline' }}>
            <div className="eyebrow">This week</div>
            <div style={{ fontSize: 11, color: 'var(--muted-2)', fontWeight: 600 }}>May 6 → 12</div>
          </div>
          <div style={{ display:'grid', gridTemplateColumns:'repeat(3, 1fr)', gap: 10, marginTop: 14 }}>
            <SummaryStat label="Alarms" value="9"/>
            <SummaryStat label="Avg." value="1:24"/>
            <SummaryStat label="Escapes" value="2" tone="red"/>
          </div>
        </div>
        {days.map((d, i) => (
          <div key={i} style={{ marginTop: 16 }}>
            <div className="eyebrow" style={{ padding: '0 4px 8px' }}>{d.date}</div>
            <div style={{ background: 'var(--card)', borderRadius: 18, padding: '4px 16px', boxShadow: 'var(--shadow-soft)' }}>
              {d.rows.map((r, j) => (
                <div key={j} className={'hist-row' + (r.escape ? ' escape' : '')}>
                  <div className="col">
                    <div className="name">{r.name}</div>
                    <div className="method">{r.method}</div>
                  </div>
                  <div/>
                  <div className="dur">{r.dur}</div>
                </div>
              ))}
            </div>
          </div>
        ))}
      </div>
      <BottomNav active="hist" onNav={onNav}/>
    </div>
  );
}

function SettingsScreen({ onClose }) {
  const [snooze, setSnooze] = useState(false);
  const [haptics, setHaptics] = useState(true);
  return (
    <div className="app">
      <div className="row between" style={{ padding: '64px 22px 14px' }}>
        <button className="fab" onClick={onClose}><Icons.Chev dir="left" s={16}/></button>
        <div className="eyebrow">Settings</div>
        <div style={{ width: 44 }}/>
      </div>
      <div className="h1">Settings</div>
      <div className="scroll pad-bottom">
        <div className="section-h"><div className="lbl">Permissions</div></div>
        <div className="card" style={{ padding: '4px 18px' }}>
          <div className="settings-row">
            <div>
              <div className="k">Notifications</div>
              <div className="v" style={{ color: 'var(--ink)' }}>Allowed</div>
            </div>
            <Icons.Check s={18} c="var(--ink)"/>
          </div>
          <div className="settings-row">
            <div>
              <div className="k">Critical alerts</div>
              <div className="v" style={{ color: 'var(--accent)' }}>Required — denied</div>
            </div>
            <button className="tlink" style={{ color: 'var(--ink)', padding: '4px 10px', background: 'rgba(11,11,12,0.06)', borderRadius: 999 }}>Fix</button>
          </div>
        </div>

        <div className="section-h"><div className="lbl">Sound</div></div>
        <div className="card" style={{ padding: '4px 18px' }}>
          {['Marimba','Radar','Beacon','Chimes','Old phone'].map((s,i) => (
            <div key={s} className="settings-row">
              <div className="k" style={{ color: 'var(--ink)', fontWeight: i === 0 ? 700 : 500 }}>{s}</div>
              {i === 0 ? <Icons.Check s={16}/> : <button className="tlink" style={{ padding: '2px 8px', fontSize: 12 }}>Preview</button>}
            </div>
          ))}
        </div>

        <div className="section-h"><div className="lbl">Behavior</div></div>
        <div className="card" style={{ padding: '4px 18px' }}>
          <div className="settings-row">
            <div>
              <div className="k">Allow snooze</div>
              <div style={{ color: 'var(--muted)', fontWeight: 500, fontSize: 12, marginTop: 4, lineHeight: 1.4, maxWidth: 220 }}>
                Off by default. Defeats the point.
              </div>
            </div>
            <Toggle on={snooze} onClick={() => setSnooze(s => !s)}/>
          </div>
          <div className="settings-row">
            <div className="k">Haptics</div>
            <Toggle on={haptics} onClick={() => setHaptics(s => !s)}/>
          </div>
          <div className="settings-row">
            <div className="k">Appearance</div>
            <div className="v" style={{ color: 'var(--muted)' }}>Auto</div>
          </div>
        </div>

        <div style={{ textAlign: 'center', padding: '32px 0 12px', fontSize: 11, color: 'var(--muted-2)', letterSpacing: '0.06em' }}>
          NFC ALARM · v0.4.1 · <span style={{ textDecoration: 'underline' }}>Privacy</span>
        </div>
      </div>
    </div>
  );
}

// ─────────────────────────────────────────────────────────────
// State machine
// ─────────────────────────────────────────────────────────────
function App() {
  const [screen, setScreen] = useState('home');
  const [alarms, setAlarms] = useState(DEFAULT_ALARMS.map(a => ({ ...a })));
  const [escSeconds, setEscSeconds] = useState(300);
  const [elapsedSec, setElapsedSec] = useState(42);
  const [wrongFlash, setWrongFlash] = useState(false);

  useEffect(() => {
    if (screen !== 'active') return;
    const id = setInterval(() => setElapsedSec(s => s + 1), 1000);
    return () => clearInterval(id);
  }, [screen]);

  useEffect(() => {
    if (screen !== 'escape') return;
    const id = setInterval(() => {
      setEscSeconds(s => {
        if (s <= 1) { clearInterval(id); setScreen('confession'); return 0; }
        return s - 1;
      });
    }, 1000);
    return () => clearInterval(id);
  }, [screen]);

  const fmt = (s) => `${String(Math.floor(s/60)).padStart(2,'0')}:${String(s%60).padStart(2,'0')}`;
  const toggleAlarm = (i) => setAlarms(arr => arr.map((a,j) => j === i ? { ...a, on: !a.on } : a));
  const simulateScan = (correct) => {
    if (correct) { setScreen('home'); setElapsedSec(0); }
    else { setWrongFlash(true); setTimeout(() => setWrongFlash(false), 1500); }
  };

  const isDarkFrame = ['active','confirm','escape','confession'].includes(screen);

  let content;
  if (screen === 'home') {
    content = (
      <HomeScreen
        alarms={alarms}
        onToggle={toggleAlarm}
        onPlus={() => setScreen('editor')}
        onSimulate={() => { setElapsedSec(0); setScreen('active'); }}
        onNav={(id) => {
          if (id === 'tags') setScreen('tags');
          else if (id === 'hist') setScreen('history');
          else if (id === 'search') setScreen('settings');
        }}
      />
    );
  } else if (screen === 'editor') {
    content = <EditorScreen onClose={() => setScreen('home')} onSave={() => setScreen('home')}/>;
  } else if (screen === 'tags') {
    content = (
      <TagsScreen
        onAdd={() => setScreen('program-1')}
        onNav={(id) => {
          if (id === 'home') setScreen('home');
          else if (id === 'hist') setScreen('history');
          else if (id === 'search') setScreen('settings');
        }}
      />
    );
  } else if (screen === 'program-1') {
    content = <ProgramStep1 onBack={() => setScreen('tags')} onNext={() => setScreen('program-2')}/>;
  } else if (screen === 'program-2') {
    content = <ProgramStep2 onBack={() => setScreen('program-1')} onScanned={() => setScreen('program-3')}/>;
  } else if (screen === 'program-3') {
    content = <ProgramStep3 onSave={() => setScreen('tags')}/>;
  } else if (screen === 'history') {
    content = (
      <HistoryScreen
        onNav={(id) => {
          if (id === 'home') setScreen('home');
          else if (id === 'tags') setScreen('tags');
          else if (id === 'search') setScreen('settings');
        }}
      />
    );
  } else if (screen === 'settings') {
    content = <SettingsScreen onClose={() => setScreen('home')}/>;
  } else if (screen === 'active') {
    content = (
      <ActiveAlarmScreen
        elapsed={fmt(elapsedSec)}
        escapeEnabled={elapsedSec >= 60}
        wrongFlash={wrongFlash}
        onScanRight={() => simulateScan(true)}
        onScanWrong={() => simulateScan(false)}
        onEscape={() => setScreen('confirm')}
      />
    );
  } else if (screen === 'confirm') {
    content = (
      <>
        <ActiveAlarmScreen
          elapsed={fmt(elapsedSec)}
          escapeEnabled
          wrongFlash={false}
          onScanRight={() => {}}
          onScanWrong={() => {}}
          onEscape={() => {}}
          dimmed
        />
        <ConfirmOverlay
          onCancel={() => setScreen('active')}
          onConfirm={() => { setEscSeconds(300); setScreen('escape'); }}
        />
      </>
    );
  } else if (screen === 'escape') {
    content = (
      <EscapeScreen
        remaining={fmt(escSeconds)}
        onScan={() => { setScreen('home'); setElapsedSec(0); }}
      />
    );
  } else if (screen === 'confession') {
    content = <ConfessionScreen onOk={() => setScreen('home')}/>;
  }

  return (
    <IOSDevice width={390} height={824} dark={isDarkFrame}>
      {content}
    </IOSDevice>
  );
}

ReactDOM.createRoot(document.getElementById('root')).render(<App/>);
