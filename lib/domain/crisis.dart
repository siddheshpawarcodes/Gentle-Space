// Checked before the model sees the text: a small model must not be the only safety net.
// shortcut: English keywords only, errs toward showing help; add languages or a classifier if needed.
final _crisis = RegExp(
  r"suicid|kill(ing)? (my ?self|him|her|them|someone)|end(ing)? (my|it) (life|all)|"
  r"(want|going|wish) (to )?(die|be dead)|wanna die|self[- ]?harm|(hurt(ing)?|harm(ing)?|cut(ting)?) my ?self|"
  r"better off (dead|without me)|no reason to (live|go on)|(don'?t|do not) want to (live|be alive|wake up)|overdos",
  caseSensitive: false,
);

bool isCrisis(String text) => _crisis.hasMatch(text.replaceAll('’', "'"));

const crisisReply =
    "I'm really glad you told me. You deserve support from a real person right now. "
    'If you might be in danger, please call your local emergency number, such as 112. '
    'In India, Tele-MANAS is 14416. In the US or Canada, call or text 988. '
    'In the UK or Ireland, Samaritans are on 116 123. '
    'Is there someone you trust who could be with you?';
