class_name KitVoices
extends RefCounted
## Taln's and Toa'uma's voices on the four-kit run (P2-84, spec v1.98): no words,
## a sound for each syllable of the line that is on the screen, the one its
## vowel asks for. Toa'uma grinds. Which file has which vowel is
## art/sound/kits/src/sounds.js's.

const CUES: Dictionary[StringName, StringName] = {KitTalkText.TALN: &"taln", KitTalkText.TOAUMA: &"uma", KitTalkText.OTHER: &"other"}
const FILES: Dictionary[StringName, Dictionary] = {
	&"uma": {"a": [2, 6], "e": [4], "i": [4], "o": [0, 3, 7], "u": [1, 5]},
	&"taln": {"a": [3], "e": [2, 6], "i": [2, 6], "o": [1, 4, 7], "u": [0, 5]},
	&"other": {"a": [1, 5], "e": [0, 3, 7], "i": [0, 3, 7], "o": [2, 6], "u": [4]},
}
const VOWELS := "aeiouy"


static func cue_of(who: StringName) -> StringName:
	return CUES.get(who, &"other")


## {at (s), file, gain, pitch} of each. The same line always sounds the same.
static func syllables(who: StringName, text: String, tuning: KitSoundTuning) -> Array[Dictionary]:
	var cue: StringName = cue_of(who)
	var each: float = 1.0 / tuning.pace.get(cue, 5.0)
	var out: Array[Dictionary] = []
	var at: float = 0.0
	var sentence: int = 0
	for word: String in text.split(" ", false):
		var vowels: Array[String] = vowels_of(word)
		for i in vowels.size():
			var files: Array = FILES[cue][vowels[i]]
			# The first of a word is the strong one, and a sentence goes down as it goes on.
			out.append({"at": at, "file": files[(out.size() + word.length()) % files.size()], "gain": 1.0 if i == 0 else 0.8,
					"pitch": 1.05 - 0.012 * minf(sentence, 8.0) + (0.02 if i == 0 else 0.0)})
			sentence += 1
			at += each * (0.92 if i < vowels.size() - 1 else 1.08)
		var last: String = word.right(1)
		if last == "\"" or last == "'":
			last = word.left(-1).right(1)
		if out.is_empty():
			continue
		if last in [".", "?", "!"]:
			out[-1].pitch *= 1.0 + tuning.asks if last == "?" else 1.0 - tuning.falls
			at += tuning.stop
			sentence = 0
		elif last in [",", ":", ";"]:
			at += tuning.comma
	return out


## The vowel of each of its syllables, roughly: at least one, none for an e at its end.
static func vowels_of(word: String) -> Array[String]:
	var out: Array[String] = []
	var plain: String = ""
	for letter in word.to_lower():
		if letter >= "a" and letter <= "z":
			plain += letter
	if plain.is_empty():
		return ["o"] as Array[String] if word.to_int() > 0 else out
	plain = plain.replace("something", "somthing").replace("sometimes", "somtimes").replace("someone", "somwun").replace("somewhere", "somwher")
	# "moves" and "walked" have one, "horses" and "waited" two.
	if plain.length() > 3 and (plain.ends_with("es") and not plain[-3] in "szxcgh" or plain.ends_with("ed") and not plain[-3] in "td" and not plain.ends_with("dred")):
		var shorter: String = plain.left(-2) + plain.right(1)
		for letter in shorter:
			if VOWELS.contains(letter):
				plain = shorter
				break
	var was: bool = false
	for i in plain.length():
		var is_vowel: bool = VOWELS.contains(plain[i]) and not (plain[i] == "y" and i == 0)
		if is_vowel and not was and not (i == plain.length() - 1 and plain[i] == "e" and not out.is_empty()):
			out.append("i" if plain[i] == "y" else plain[i])
		was = is_vowel
	if out.is_empty():
		out.append("e")
	return out
