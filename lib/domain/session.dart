/// The talking itself is led by the model. This holds what the app decides: when to check
/// safety, when someone wants help, and which small exercise to offer if they do.
library;

String companionName(bool male) => male ? 'Sage' : 'Mira';

bool _match(String pattern, String text) => RegExp(pattern, caseSensitive: false).hasMatch(text.replaceAll('’', "'"));

/// Long enough to say something about what is going on.
bool substantive(String text) => text.split(RegExp(r'\s+')).length >= 4;

/// Despair that is not an explicit crisis: worth asking about safety, gently.
bool soundsDespairing(String text) => _match(
  r"hopeless|worthless|nothing matters|no point|pointless|tired of (everything|living|life)|give up|giving up|can'?t cope",
  text,
);

/// An answer to the safety question that is not a clear no and not a change of subject.
bool affirms(String text) => _match(
  r"^\W*(yes|yeah|yep|sometimes|a (bit|little|few)|kind of|sort of|maybe|i (have|do|think so|guess)|often|"
  r"all the time|lately|i don'?t know|not sure)\b",
  text,
);

bool asksForHelp(String text) => _match(
  r"what (should|can|do) i do|how (do|can|should) i (stop|deal|cope|get|feel|handle|fix|sleep|calm)|help me|"
  r"(any|some) (advice|suggestion)|give me (a )?(solution|advice|exercise)|try something|what would help",
  text,
);

/// A short yes to "would you like to try something?".
bool accepts(String text) =>
    text.split(RegExp(r'\s+')).length <= 6 &&
    _match(r"^\W*(yes|yeah|yep|sure|ok|okay|please|let'?s|i would|i'?d like|go ahead|alright)\b", text);

typedef Session = ({String title, String guide, String task});
typedef Plan = ({String focus, String words, List<Session> sessions});

// Common self-help exercises. The first plan whose words match wins, so causes come before moods.
// shortcut: English keywords, three sessions each; have a clinician review and extend before a public release.
const plans = <Plan>[
  (
    focus: 'your grief',
    words:
        r'\b(died|dies|death|passed away|funeral|lost my (mom|mum|dad|mother|father|brother|sister|friend|son|daughter|wife|husband|grand\w+|pet|dog|cat))\b',
    sessions: [
      (
        title: 'making room for grief',
        guide: 'Grief has no timetable. It comes in waves, and every wave is a sign of how much they mattered.',
        task: 'set aside ten minutes a day to remember them, by writing, looking at a photo or talking to them',
      ),
      (
        title: 'looking after yourself',
        guide: 'Loss is heavy on the body too, and small routines can hold you up while it hurts.',
        task: 'eat, drink water and rest at regular times, even in small amounts',
      ),
      (
        title: 'carrying them with you',
        guide: 'Healing is not forgetting. It is finding a gentler way to keep them close.',
        task: 'share one memory of them with someone, or do one small thing in their honour',
      ),
    ],
  ),
  (
    focus: 'your heartbreak',
    words:
        r'\b(break ?up|broke up|heart ?broken|heart is broken|divorce\w*|cheat\w*|relationship|girlfriend|boyfriend|marriage|my ex|left me|dumped)\b',
    sessions: [
      (
        title: 'letting it hurt',
        guide:
            'A broken heart is a real loss. Fighting the wave of feeling makes it longer; letting it pass makes it shorter.',
        task: 'write them a letter in your journal that you will never send',
      ),
      (
        title: 'breaking the loop',
        guide: 'Each time we check their messages or their profile, the wound opens again.',
        task: 'stop checking on them for a few days, and breathe slowly for a minute when the urge comes',
      ),
      (
        title: 'coming back to yourself',
        guide: 'Part of you may have gone quiet. It is still there, and it can be woken gently.',
        task: 'do one thing this week that is only yours, and see someone who likes you as you are',
      ),
    ],
  ),
  (
    focus: 'your low mood',
    words: r'\b(depress\w*|dippress\w*|hopeless|empty|numb|sad|worthless|no interest|cry\w*|low|unhappy|failure)\b',
    sessions: [
      (
        title: 'small actions first',
        guide:
            'When we feel low we stop doing things, and doing less pulls us lower. We break that circle with one tiny action, before we feel like it.',
        task: 'do one small thing each day, like a short walk or a shower, and notice how you feel afterwards',
      ),
      (
        title: 'answering harsh thoughts',
        guide: 'A low mind says things like nothing will change. Those are thoughts, not facts.',
        task: 'write one harsh thought a day in your journal, and beside it what you would tell a friend',
      ),
      (
        title: 'people and meaning',
        guide: 'Low mood draws us away from people, yet company lifts it, even when it takes effort.',
        task: 'reach out to one person, and plan one thing that used to matter to you',
      ),
    ],
  ),
  (
    focus: 'your sleep',
    words: r"\b(sleep\w*|slept|insomnia|awake|nightmare\w*)\b",
    sessions: [
      (
        title: 'a steady rhythm',
        guide: 'Your body sleeps best when the day starts at the same time, even after a bad night.',
        task: 'get up at the same time every day, and keep your phone out of bed',
      ),
      (
        title: 'the bed is for sleep',
        guide: 'Lying awake and struggling teaches the mind that bed is a place to worry.',
        task: 'get up if you are awake for about twenty minutes, sit somewhere dim, and return when sleepy',
      ),
      (
        title: 'unloading the mind',
        guide: 'A mind that has written its worries down does not need to hold them all night.',
        task: 'write tomorrow\'s worries in your journal an hour before bed, then try the Before sleep meditation',
      ),
    ],
  ),
  (
    focus: 'your worry and stress',
    words:
        r'\b(anxi\w*|panic\w*|worr\w*|nervous|scared|afraid|fear\w*|overthink\w*|stress\w*|pressure|exam\w*|tense)\b',
    sessions: [
      (
        title: 'calming the body',
        guide: 'Worry rings an alarm in the body. A slow breath out tells the alarm it can rest.',
        task: 'do the box breathing in Wellness twice a day',
      ),
      (
        title: 'a time for worry',
        guide: 'Worry takes all day if we let it. We can give it a fixed place instead.',
        task: 'keep fifteen minutes each evening for worries, and note any that come earlier to look at then',
      ),
      (
        title: 'one step at a time',
        guide: 'What we avoid grows. A very small step shows the mind it can cope.',
        task: 'pick one thing you have been avoiding and do only the first two minutes of it',
      ),
    ],
  ),
  (
    focus: 'your anger',
    words: r'\b(angry|anger|rage|furious|irritat\w*|temper|frustrat\w*)\b',
    sessions: [
      (
        title: 'catching it early',
        guide: 'Anger shows in the body first, as heat, a tight jaw or a fast heart.',
        task: 'notice that first sign, and step away for a few minutes before you answer',
      ),
      (
        title: 'what is under it',
        guide: 'Under anger there is often hurt, fear or a need that was not met.',
        task: 'write in your journal what you were really feeling after an angry moment',
      ),
      (
        title: 'saying it calmly',
        guide: 'A need said calmly is easier to hear than blame.',
        task: 'tell one person a need using the words: I feel, when, and I would like',
      ),
    ],
  ),
  (
    focus: 'your loneliness',
    words: r'\b(lonely|loneliness|alone|no friends|isolat\w*|left out)\b',
    sessions: [
      (
        title: 'being kind company',
        guide: 'Loneliness often tells us we are unwanted. That voice is not the truth about you.',
        task: 'do something pleasant for yourself each day, as you would for a guest',
      ),
      (
        title: 'small moments of contact',
        guide: 'Closeness grows from many small moments, not one big one.',
        task: 'greet someone or send one short message each day',
      ),
      (
        title: 'finding your people',
        guide: 'It is easier to make friends where something is already shared.',
        task: 'try one group, class or activity, nearby or online',
      ),
    ],
  ),
  // Matches anything, so it stays last.
  (
    focus: 'what is weighing on you',
    words: '',
    sessions: [
      (
        title: 'naming what you feel',
        guide: 'A feeling that has a name is easier to carry.',
        task: 'write each evening what you felt, what started it and what made it a little easier',
      ),
      (
        title: 'what you can change',
        guide: 'Some of a problem is ours to move, and some is not. Seeing which is which saves strength.',
        task: 'list what you can change and what you cannot, and take one small step on the first list',
      ),
      (
        title: 'looking after the basics',
        guide: 'Sleep, food, movement and company are the ground everything else stands on.',
        task: 'give each of those four a little care every day',
      ),
    ],
  ),
];

/// The main trouble (the first line) decides; everything else is the fallback.
Plan planFor(List<String> told) {
  for (final text in [told.firstOrNull ?? '', told.join(' ')]) {
    for (final plan in plans) {
      if (plan.words.isNotEmpty && RegExp(plan.words, caseSensitive: false).hasMatch(text)) return plan;
    }
  }
  return plans.last;
}

Plan planByFocus(String focus) => plans.firstWhere((p) => p.focus == focus, orElse: () => plans.last);

/// How Sage offers exercise number [index], counted from 0. It is an invitation, not homework.
String sessionScript(Plan plan, int index) {
  final s = plan.sessions[index];
  final care = index == 0 ? ' And if this stays heavy, a doctor or counsellor can help too.' : '';
  return "Here's something small we could try for ${plan.focus}: ${s.title}. ${s.guide} "
      'If it feels right, before we next talk, ${s.task}. You can tell me how it goes, or leave it.$care';
}
