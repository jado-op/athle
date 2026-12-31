// Every word on the page. A picture is named the way the picture run names it.
export const LEAD = {
  title: 'Your week is on the screen from the first question to Home.',
  text: 'This is the new setup in the real iPhone app. The athlete marks their week, and the plan grows into the same seven days. Everything comes from the planner the app already uses.',
  small: 'Photographed and filmed on Apple’s iPhone simulator, not on a phone in someone’s hand. The ski racer is made up: 17, training on snow Monday, Tuesday and Thursday, a race on Saturday. The new setup is switched off in the app, and nothing has been released.',
};
export const FILMS = [
  { id: 'film-new', name: 'The Living Week.', note: 'From the first page to Home.', w: 603, h: 1311 },
  { id: 'film-old', name: 'The setup from before.', note: 'The same athlete. The race on Saturday can’t be entered here.', w: 603, h: 1311 },
];
export const ROWS = [
  { id: 'way', name: 'From the first page to Home', say: 'The week stays in view the whole way. What the athlete said is solid, what ATHLE suggests is dashed.', pics: [
    ['big/new-01-opening', 'The first page', 'The dots of the logo settle into the athlete’s real next seven days.'],
    ['big/new-02-sport', 'The sport', 'It uses the sport’s own words from here on: a ski racer trains and races.'],
    ['big/new-03-week-empty', 'An empty week', 'Tap a day, draw across several, or say it in a sentence.'],
    ['big/new-04-week', 'The week, answered', 'Three training days and a race.'],
    ['big/new-09-place', 'Strength and place', 'Two short questions with the week above them.'],
    ['big/new-10-plan-1', 'The plan', 'The same week, now with what ATHLE suggests and why.'],
    ['big/new-11-day-race', 'A tap on race day', 'Every day says what it is and why.'],
    ['big/new-16-home-0', 'Home', 'The same days, in the app.'],
  ] },
  { id: 'before', name: 'The setup from before', say: 'It stays in the app and can be switched back at any time.', pics: [
    ['big/old-01-opening', 'The first page', ''], ['big/old-02-sport', 'The sport', ''], ['big/old-03-experience', 'Strength training', ''],
    ['big/old-04-place', 'The place', ''], ['big/old-06-week', 'The week', 'A competition only today or tomorrow. The race on Saturday can’t be said here.'], ['big/old-07-plan-1', 'The first workout', ''], ['big/old-08-home-0', 'Home', ''],
  ] },
  { id: 'calendar', name: 'The week you never type', say: 'Many teams already have a calendar on the athlete’s phone. ATHLE can read the week from there, so nobody has to enter it.', pics: [
    ['big/calendar-1-offer', 'One quiet line', '“Already in your calendar?” Tapping the days works just as before.'],
    ['big/calendar-2-which', 'The right one comes first', 'The calendar with training in it stands above family and holidays.'],
    ['big/calendar-3-found', 'What ATHLE found', 'Shown before anything is used.'],
    ['big/calendar-5-week', 'The week is there', 'Three training days and the race, without typing.'],
    ['big/calendar-6-days', 'One day can still differ', 'The calendar answers. The athlete has the last word.'],
    ['big/calendar-7-plan-1', 'The plan', 'Built around it, by the same planner.'],
  ] },
  { id: 'correct', name: 'Changing an answer', say: 'Any answer can be changed from the last page. Nothing else is asked again.', pics: [
    ['big/new-05-days-menu', 'One day differently', 'Every week, only this week, not this week, or not sure yet.'],
    ['big/new-07-question', 'A sentence is read back', 'Nothing is written into the week before the athlete says it’s right.'],
    ['big/new-07-not-right', '“Not right”', 'The athlete’s own words are still there to correct.'],
    ['big/new-13-back-to-week', 'Back from the plan', ''],
    ['big/new-13-wednesday-added', 'Wednesday added', ''],
    ['big/new-15-plan-changed-1', 'The plan follows', ''],
  ] },
  { id: 'try', name: 'Trying a change', say: 'The preview from Project 1. The confirmed week stays as it is until the athlete keeps the change.', pics: [
    ['big/new-12-try-1-open', 'What could change today', ''], ['big/new-12-try-2-changed', 'Training today after all', ''], ['big/new-12-try-2-minutes', 'Only 25 minutes', ''], ['big/new-12-try-3-week-untouched', 'Closed without keeping it', 'The week is unchanged.'],
  ] },
  { id: 'unknown', name: 'When the week isn’t clear, or something hurts', say: 'A missing answer stays missing. ATHLE says what can still change and doesn’t fill it in.', pics: [
    ['big/unsure-1-week', '“Not sure yet”', 'A full answer, not a skipped question.'], ['big/unsure-2-plan-1', 'The plan without the days', ''],
    ['big/nofixed-1-week', 'No fixed days', ''], ['big/nofixed-1-kept', '“I can’t train Friday”', 'Read back first, then kept as a day off.'], ['big/unread-1', 'A sentence it can’t read', 'It says so and shows the way by hand.'],
    ['big/hurts-1-asked', 'Pain said in passing', '“My knee hurts” comes before anything about the days.'], ['big/asked-1-where', '“It hurts”, without a place', 'ATHLE asks where, with the app’s own question.'], ['big/hurts-4-plan-1', 'The plan with open pain', 'No weekday is promised.'],
  ] },
  { id: 'short', name: 'When time runs out during a workout', say: 'Practice comes closer, or the day gets shorter. ATHLE shortens the workout, so nobody has to skip exercises one by one.', pics: [
    ['big/soon-en-0-said', 'ATHLE notices', 'It knows when practice starts and when this workout would end.'],
    ['big/soon-en-1-ready', 'The version that fits is ready', 'It leaves at least ten minutes before practice when it can, and shows what stays and what goes.'],
    ['big/soon-en-2-taken', 'Shorter, two taps later', 'Undo brings the longer workout back.'],
    ['big/soon-de-0-said', 'German, dark', ''],
    ['small/soon-large-3-rest', 'Small phone, very large text', 'The rest clock and Undo stay clear of the buttons.'],
  ] },
  { id: 'everyone', name: 'Small phone, large text, dark, other languages', say: '', pics: [
    ['small/new-04-week', 'The smallest iPhone', ''], ['small/new-10-plan-1', 'The plan on it', ''], ['big/large-0-opening', 'Very large text', ''], ['big/large-2-week', 'The week in large text', 'The days become a list.'],
    ['big/dark-1-week', 'Dark', ''], ['big/de-3-answered', 'German', ''], ['big/ja-3-answered', 'Japanese', ''],
  ] },
];
export const TABLE = [
  ['What does my week look like?', 'Practice days, asked last. Not on the page with the first workout.', 'On every page from the start.'],
  ['When is my race?', 'Only today or tomorrow.', 'On its day, or on any later date.'],
  ['Where does training fit?', 'Seen in the app afterwards.', 'In the same seven days, dashed.'],
  ['What if one week is different?', 'Every practice day counts for every week.', 'One day can be changed for one week.'],
  ['What if I don’t know yet?', 'No answer for it.', '“Not sure yet”, and the plan says what can change.'],
  ['What if I change my mind?', 'Back through the pages.', 'Straight to that answer. The rest stays.'],
];
export const DETAILS = [
  ['The best way to type a week is not to', 'We asked whether this question could be left out. For athletes with a team calendar, it can. Nothing is connected until the plan is built, and Undo takes it all back.', 'small/calendar-4-line'],
  ['A skier has races, not games', 'The pages for the calendar counted “4 games” for a ski racer and called every one “Home”, though the calendar never said where. Now each sport reads its own words, and ATHLE says only what it knows.', 'big/calendar-3-found'],
  ['The words you typed are never thrown away', 'If someone types “my head hurts” and goes straight to Continue, ATHLE reads it first. Before the review, that sentence was lost.', 'big/asked-4-head'],
  ['A maybe looks like a maybe', 'While practice days aren’t known, suggested workouts carry a “?” instead of looking settled.', 'big/unsure-2-plan-1'],
  ['“Not right” gives your sentence back', 'Nobody types the whole thing again to fix one day.', 'big/new-07-not-right'],
  ['Trying is not changing', 'Close the preview and the week is exactly as it was.', 'big/new-12-try-3-week-untouched'],
  ['A day off is respected everywhere', '“I can’t train Friday” is read back, marked and planned around. A day off that comes from an emergency can’t be edited away in the setup. A second reviewer found that gap.', 'big/nofixed-1-kept'],
  ['A question with one answer isn’t asked', 'A short workout first asked “How long do you have?” and offered only one time. Now the shorter version is simply there.', 'big/one-en-2-question'],
  ['In time means with time to get there', 'ATHLE warned about practice at 10:14 and offered a workout done around 10:14. The pictures showed it, no test had. Now the warning and the offer use the same ten minutes.', 'big/soon-en-1-ready'],
  ['The keyboard makes room', 'After “Not right” the keyboard stayed open and covered Continue. No test had noticed. The pictures did.', 'big/new-13-back-to-week'],
  ['Large text gets its own week', 'Seven narrow columns can’t hold large letters, so the days become a list.', 'big/large-2-week'],
  ['The check-in no longer waits for a sensor', 'It could show a spinner for more than ten seconds while Apple Health answered. Now it waits 1.5 seconds at most.', 'big/checkin-first'],
];
export const OPEN = [
  ['No athlete has used it.', 'Whether the week is really understood faster is a guess until twelve people have tried both setups.'],
  ['No real iPhone, no VoiceOver.', 'One-handed use, the feel of drawing and the spoken version are built but unproven.'],
  ['The calendar was an invented one.', 'The iPhone’s own permission question and a real team calendar haven’t been tried.'],
  ['The microphone.', '“I have ten minutes” can be said during a workout, in English and German. Nobody has said it to a real phone yet.'],
  ['Several sports.', 'All practice counts as the main sport’s. The page now says where the other days go, but the plan doesn’t tell them apart.'],
  ['Competitions have no time.', 'How the app stores “time not known” is a decision Jacob still has to make.'],
  ['Languages.', 'The seven languages are machine translations. No native speaker has read these pages.'],
  ['Training history.', 'The plan was checked for new athletes. Long histories are still unverified.'],
];
