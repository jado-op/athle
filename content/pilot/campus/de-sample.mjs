// One option set with its three pilot activities in German, MACHINE TRANSLATED and not read by a native speaker or teacher.
// Only to see whether the checks still work.
const set = ['Die Leute darin sind anders.', 'Sie hat etwas anderes gemessen.', 'Es gab keine Vergleichsgruppe.'];
const de = (id, right, prompt) => ({ id: `long-term.reading-a-study#${id}`, prompt, best: set[right], wrong: set.filter((_, i) => i !== right) });
export const DE = [
  de('recognize', 0, 'Du bist 14 und willst höher springen. In einer erfundenen Studie machte eine Gruppe von Profis über 30 ein neues Training, eine andere Gruppe nicht. Die erste Gruppe sprang danach höher. Warum solltest du vorsichtig sein?'),
  de('apply', 1, 'Eine Werbung verspricht jungen Schwimmern, dass ein Training sie schneller macht. In der erfundenen Studie dahinter machte eine Gruppe junger Schwimmer das Training, eine andere nicht. Die erste Gruppe hatte mehr Spaß am Training. Warum solltest du vorsichtig sein?'),
  de('limits', 2, 'In einer erfundenen Studie testeten sich alle Schüler einer Klasse in deinem Alter einen Monat lang selbst. Ihre Noten waren besser als im Monat davor. Du willst auch bessere Noten. Warum solltest du trotzdem vorsichtig sein?'),
];
