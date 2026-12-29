// Which photograph is which: name on the page → source. Run through build.mjs with the folders of the picture runs.
const L = 'walk/master/n/', J = 'walk/redesign/n/', C = 'walk/combined/n/', N = 'n/', P = 'proto/', B = 'drawn/';
export const PICS = { 'home-live': L + 'home-1', 'home-ours': N + 'ours-4-home-after-1', 'home-both': C + 'home-1', 'home-next': P + 'sore',
  'setup-live': L + 'setup-9', 'setup-live-2': L + 'setup-20', 'setup-both': C + 'setup-3', 'setup-both-2': C + 'setup-7', 'setup-next': P + 'around', 'setup-next-2': P + 'setup-2',
  'checkin-live': L + 'checkin-1', 'checkin-both': C + 'checkin-1', 'checkin-next': P + 'differs',
  'nav-live': L + 'home-1', 'nav-ours': N + 'ours-4-home-after-1', 'nav-jacob': N + 'red-workout-1', 'nav-both': C + 'home-1', 'nav-next': P + 'sore',
  'workout-live': L + 'workout-1', 'workout-ours': N + 'ours-workout-1', 'workout-jacob': N + 'red-workout-1', 'workout-both': C + 'workout-1', 'workout-next': P + 'week',
  'change-ours': N + 'ours-2-live-1', 'change-jacob': J + 'editweek-1', 'change-both': N + 'comb-2-live-1', 'change-next': P + 'try',
  'live-live': L + 'live-0', 'live-both': C + 'live-0', 'live-both-2': C + 'live-4', 'live-next': B + '3',
  'twin-live': L + 'twin-1', 'twin-both': C + 'twin-1', 'twin-next': B + '4', 'campus-live': L + 'campus-1', 'campus-jacob': J + 'campus-1', 'campus-both': C + 'campus-1', 'campus-next': B + '5',
  'progress-live': L + 'progress-1', 'progress-both': C + 'progress-1', 'games-live': 'games-live', 'games-both': C + 'addgame-1', 'games-next': P + 'tomorrow',
  'tell-live': L + 'tell-answer-1', 'tell-ours': N + 'ours-6-tell-two-1', 'tell-jacob': J + 'tell-answer-1', 'tell-both': C + 'tell-answer-1', 'tell-next': P + 'read',
  'me-live': L + 'me-1', 'me-jacob': J + 'me-1', 'me-both': C + 'me-1' };
