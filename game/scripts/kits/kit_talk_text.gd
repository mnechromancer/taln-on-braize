class_name KitTalkText
extends RefCounted
## Everything Taln and Toa'uma say on the four-kit run (P2-54, spec v1.69), in
## one place. BOOK is plain text: "# name" begins a talk or a pool, an empty
## line ends a piece, "T:" is Taln, "U:" is Toa'uma, and "O:" is whoever speaks
## with Toa'uma's voice when it isn't him. Change a line here and it is changed
## in the game.
##
## A talk (TOPICS) is told piece by piece over many runs, a few of them side by side
## (KitTalk.topic). A piece stops before its neat last line, not after it. A pool
## is one piece at a time, none twice before all are used: "<station>.begin",
## ".fortress", ".held" and ".closed"; "bark.<what happened>"; "after.<memory>",
## what they say once he has given that memory up; "more.begin", ".fortress",
## ".held" and ".closed", for any station once its own are used; "way.begin", "way.<station>" once
## he goes without that one's thing, "way.held", "way.closed", "way.deep" far down
## and "way.end1" to "way.end6" at his wall, all on the whole way (KitMarch); "other", when somebody
## else has Toa'uma's voice (he is kind, and his grammar is right); "past.<call>",
## a call as it is on Roshar, where there is no Well, and what only happens there
## (a storm, a copy of him leaping, a boat: KitTalk.there); "left.<what>", what he
## left here last time (KitRemains), with "_far" once he has given up so much that
## he doesn't know it is his; "knack.<way>", one of a kit's two ways the first times
## it does something (KitKnack); "land.<map>", what stands behind that map, and
## "light.out", ".back" and ".last", a light there that went out or came back since
## he was last here (KitLandmark);
## "bet.<what>", what Toa'uma bets he can't do, "bet.first", ".done", ".shout",
## ".not" and ".pot", with so many stones in there (KitBets): {n} is how many he asks for,
## {best} the most Taln ever did, {last} his last one in this run, {hits} the same
## where it is how many he struck, {pot} the stones. Without that number yet, a
## piece that says it waits;
## "part.<movement>", how he is by now (KitTalk.PARTS, P2-133): these come one after
## the other, in the order they stand here, so put a new one where it belongs;
## "was.<what>", what stood out in the run that is just over, on its end screen
## (KitNoticed): {n} is how many of them, where it is about that.
##
## Taln is plain and never resents the nine. Toa'uma leaves out his articles.
## Nobody says he wins, and nobody says that somebody will come.

const TALN := &"taln"
const TOAUMA := &"toauma"
const OTHER := &"other"
const LETTERS: Dictionary[String, StringName] = {"T:": TALN, "U:": TOAUMA, "O:": OTHER}

## The talks, in the order they come up.
##   from: stations he has Held by then.   at: told there first. Each station has one
##     he can't give up, some have one he can as well.
##   tells, word: who asks where he was when they go on, and what the other says.
##   memory, kit: he can give it up once it is told, and that kit gets it.
##   enough: so many pieces are enough for that. The rest stays untold until he
##     knows it again, and "after.<memory>" may say nothing of it.
##   past: told back on Roshar (P2-57) and nowhere else.
##   runs: one whole conversation in one piece (P2-164, spec v2.75). It goes on for as
##     long as it is quiet, and whatever happens cuts it wherever it is: so nothing
##     in it is a last line, and it isn't in the pieces between two runs.
const TOPICS: Dictionary[StringName, Dictionary] = {
	&"horse": {"from": 0, "at": &"shelf", "tells": TALN, "word": "Horse.", "memory": "The gray horse", "kit": &"meteor", "enough": 3},
	&"shout": {"from": 0, "at": &"shelf"},
	&"thanks": {"from": 0, "runs": true},
	&"behind": {"from": 0, "runs": true},
	&"strap": {"from": 0},
	&"day": {"from": 0, "at": &"watch", "tells": TALN, "word": "Going up."},
	&"left": {"from": 1},
	&"roof": {"from": 0, "tells": TALN, "word": "Roof.", "memory": "The roofs", "kit": &"meteor"},
	&"sword": {"from": 1, "at": &"gates", "tells": TALN, "word": "Sword.", "memory": "Kalak's sword", "kit": &"earth", "enough": 4},
	&"laugh": {"from": 1, "runs": true},
	&"palm": {"from": 1},
	&"quiet": {"from": 1, "runs": true},
	&"body": {"from": 1},
	&"bread": {"from": 1, "tells": TALN, "word": "Bread.", "memory": "Ash's bread", "kit": &"plague", "enough": 3},
	&"right": {"from": 1, "runs": true},
	&"wound": {"from": 1, "runs": true},
	&"cold": {"from": 1, "runs": true},
	&"crack": {"from": 1},
	&"door": {"from": 1, "at": &"gates", "tells": TALN, "word": "Harl's foot."},
	&"hill": {"from": 1, "tells": TOAUMA, "word": "Shovels."},
	&"cousin": {"from": 1, "tells": TOAUMA, "word": "Your cousin."},
	&"scared": {"from": 2, "runs": true},
	&"eat": {"from": 2, "runs": true},
	&"knock": {"from": 2},
	&"recruits": {"from": 3, "at": &"quiet_field", "tells": TALN, "word": "Soldiers.", "memory": "The first thirty-six", "kit": &"summon", "enough": 3},
	&"mouthful": {"from": 3, "at": &"quiet_field", "tells": TALN, "word": "Boot in his mouth."},
	&"count": {"from": 2, "at": &"count", "tells": TALN, "word": "Wall."},
	&"bump": {"from": 2, "runs": true},
	&"under": {"from": 2, "runs": true},
	&"who": {"from": 2},
	&"eels": {"from": 2, "at": &"descent", "tells": TALN, "word": "Eels."},
	&"sleep": {"from": 3, "runs": true},
	&"climb": {"from": 3, "runs": true},
	&"hold": {"from": 3, "runs": true},
	&"place": {"from": 3, "runs": true},
	&"sole": {"from": 2},
	&"guess": {"from": 2},
	&"nale": {"from": 3, "tells": TALN, "word": "Nale.", "memory": "Nale and the hay", "kit": &"earth", "enough": 4},
	&"thistle": {"from": 3, "at": &"muster", "tells": TALN, "word": "Thistles."},
	&"boots": {"from": 3, "tells": TALN, "word": "Boots.", "memory": "The boots", "kit": &"summon"},
	&"song": {"from": 4, "memory": "His grandmother's song", "kit": &"plague"},
	&"rain": {"from": 4, "tells": TALN, "word": "Rain.", "memory": "Jezrien in the rain", "kit": &"summon"},
	&"woman": {"from": 4, "at": &"parting"},
	&"stop": {"from": 4, "runs": true},
	&"out": {"from": 4, "runs": true},
	&"wash": {"from": 4, "runs": true},
	&"early": {"from": 4, "runs": true},
	&"keep": {"from": 4},
	&"pot": {"from": 4, "tells": TALN, "word": "Your grandmother."},
	&"oath": {"from": 5, "at": &"muster", "tells": TALN, "word": "Your oath.", "memory": "The oath", "kit": &"earth"},
	&"home": {"from": 5, "runs": true},
	&"dream": {"from": 5, "runs": true},
	&"orders": {"from": 5, "runs": true},
	&"tooth": {"from": 5},
	&"chicken": {"from": 5},
	&"after": {"from": 6, "runs": true},
	&"tell": {"from": 6, "runs": true},
	&"over": {"from": 6, "runs": true},
	&"nine": {"from": 6, "at": &"stair"},
	&"name": {"from": 7, "memory": "His name", "kit": &"all"},
	&"eleven": {"at": &"eleven", "past": true, "tells": TALN, "word": "Crab."},
	&"night": {"at": &"night", "past": true, "tells": TALN, "word": "Ones with your face."},
	&"ferry": {"at": &"ferry", "past": true, "tells": TALN, "word": "Boat."},
	&"pass": {"at": &"pass", "past": true, "tells": TALN, "word": "Auntie."},
	&"lake": {"at": &"lake", "past": true, "tells": TALN, "word": "Fish."},
}
## Said by whoever tells it, before he goes on.
const WHERE_WAS_I := "Where was I?"
## Said before a line that was heard before, by whoever says it again.
const AGAIN: Dictionary[StringName, Array] = {
	TALN: ["What I was going to say.", "Anyway."],
	TOAUMA: ["I was talking.", "I say it again."],
}

## Told again, a pool gives another piece each time; a talk is told once.
const BOOK := """
# horse
T: I had to give my spear in, and they put me on the horses.
U: I thought you were soldier.
T: So did I. It was me and two boys, and you'd start at one end with the buckets, and by the time you got to the other end the first ones were empty.

T: There was this gray mare that'd come back without her man, and nobody wanted to do her.
U: I would do her.
T: You wouldn't. She bit, and she'd wind herself right up to the post, and you had to go in under her and walk her back.

U: What was her name, this horse?
T: Oh, it was on a list somewhere.
U: So you looked in list, every time you want her to come?
T: You didn't want her to come.

U: This is horse who bites.
T: Yes. She had the end off Orrin's finger. He went round and showed everybody.

T: I did that mare's feet myself because nobody else would go in with her. You had to keep your shoulder up against her the whole time, so she couldn't get her head round.

T: They wanted all the horses, up by the river, and I told them she was lame.
U: Did they believe you?
T: No.

U: So where is she now, horse?
T: Somebody had her. There was a new man in the yard by then.

# nale
U: Who was it who picked you?
T: Nale.
U: Is that one with horses?
T: No, that was me.

T: Nale told me I'd got the hay in the wrong place.
U: Did you have it in wrong place?
T: No! The roof leaked on the other side.

T: The next morning Nale was back about the hay again. He wanted to know had I thought of putting it up on something. Well, of course I'd thought of it!

T: So about a month after that Nale says, there's to be ten of us, and we've got nine, and I've told them you.
U: Told them you for what?
T: That's what I said.

T: So I went round there that night and got Nale up. I'd got it all ready, what I was going to say, and he gave me something to eat.

T: Two days we were at it, me and Nale. Somebody kept bringing food in and taking it away again.
U: Over this?
T: Over that, and then it was about whether you can hang a man for a cow.

T: I said to Nale, what if I don't? And he said, then we'll have to ask somebody else, and he went off to ask somebody else.

# pot
U: What is it that you feed, in here with me?
T: It's a sort of starter. Like you'd have for bread, only you don't bake it. My grandmother brought it over with her.

T: My grandmother's lot could only take what they'd got on. So she had two dresses on, and the starter tied round her here. She was sixty then, sixty-odd.

T: My mother couldn't stand it. She said it was like living with a goat.

T: It got in the well once, when I was six or so, and our whole side of the village was sick for a week. She made me swear not to tell anyone.

T: You never give it meat, that was the main thing. She was very strict about that.
U: And what do you give it here?
T: Whatever there is.

# woman
U: She had you by arm, that one who brought me. Do you remember this?
T: No.

T: She told me you'd talk and I wasn't to be frightened. Then you shouted something and I dropped you.
U: I was asleep!

T: That woman hadn't got any shoes on.
U: She had shoes when we left.
T: Well, she hadn't when I saw her.

T: You didn't talk at all for the first few days.
U: I talked!
T: I didn't hear you.

U: What did she look like to you?
T: I couldn't see her face. The light was behind her.

U: She who brought me had cart, and after that she had no cart. I don't know what happened to it. I was asleep.

U: She did ask me if I come here. I want you to know this. I said yes. I thought it was for one season.

T: Did she ever say why she'd come to me?
U: No.
T: You could have asked.
U: You also!

# recruits
T: The first lot I ever had was thirty-six. Somebody'd given me a list, but he'd written it down how it sounded.

T: I'd shout, feet, at that first lot, and they'd all look down at their feet, and I'd be stood there trying to think what I'd wanted them to do with them.

T: I had one who couldn't march, Dob. He'd go off on the wrong foot and then the whole row was wrong.
U: Put him in front.
T: I'm not putting him in front.

T: There were two brothers I couldn't tell apart, Edrin and Mott, so I used to shout both names.

T: Harran was the quick one. He'd take the others through it again after I'd gone off. I told him to stop that, and then they got worse.

U: You had them whole summer?
T: No, no. Nine days, I think it was.

U: And how many came home, of your thirty-six?
T: Eleven. Dob did.
U: And quick one?
T: Harran? No.

# cousin
U: My cousin is cliff. I told you this already.
T: That's the one who got married?
U: No, that is other cousin. This one is by sea.

U: People come all day to look at him. They bring lunch and sit on him.
T: Doesn't he mind?
U: He complains. He complains all day.

U: From him to me it's two days more. There is river, and then some goats, and then no, then it's road, and then me.

U: At wedding he would not speak to me. All because I said to her family he is crumbling. And he was! On one side!

T: Did you two ever make it up?
U: I sent somebody to him with message, that he should look at his left side.

U: He is probably in sea by now.
T: You don't know that.
U: He was leaning when I left!

U: When you get out you can go and look at my cousin, and then you come back and tell me does he still lean.
T: It's a bit out of my way.

# bread
T: Ash did the cooking for a bit, when the cook was ill. We'd all said we'd take turns.

T: Ash did a loaf. She'd put it right down in the coals, I don't know who'd told her that. It was black.

T: Nale had some more of the bread. Jezrien said he'd eaten earlier on, and I'd been with him since the morning and he hadn't had a thing.

T: Chana wouldn't touch the bread. She said she'd rather go without, and Ash heard her, so then we had that all evening.

T: Ash was good at drawing, though. She did all of us one night, round the fire.
U: Do you have it still?
T: No. Kalak had it, I think.

# sword
U: Didn't you have good sword before?
T: I've had lots.
U: From Kalak.
T: Oh, that one.

U: And where is it now, this sword?
T: In a river.

T: Kalak kept asking to see the sword. He wanted to look at the edge.
U: And what did you say?
T: I said I'd left it with the horses.

T: So I told Kalak it'd been stolen, and then he wanted to know who by.

T: Kalak put a lock on my door after the sword went. He came round with his tools and he wouldn't hear of it, he was there till it got dark.

T: He knew about the sword the whole time, Kalak. Chana had told him.
U: So why did he put lock?
T: I never asked him.

# crack
U: Something is wet in here. I am sitting in wet.
T: Hold on, let me look. Oh. There's a crack in it, down by the bottom, on the left side. It's not very long.

U: This crack is because you jump.
T: It's not because I jump. I've been jumping for years.
U: Yes! For years! And now there is crack!

T: I could put some mud in that crack.
U: What mud? There is no mud here.
T: Well, ash then, if I wet it first.
U: With what do you wet it?
T: What do you think?
U: No. You will not do that.

T: I've put some ash in the crack. Don't touch it for a bit, it's wet. I'd leave it till tomorrow if I were you.

T: Do you want to go on the front for a bit? The crack might dry out.
U: Can you fight like this?
T: I can try it.

T: I picked up some of that black stuff for your crack, off the big one that came down. It goes soft if you warm it up. It stinks a bit.

T: Is it dry in there now?
U: Yes.
T: Good. Let me know if it isn't.

# knock
U: Somebody is knocking under floor. Not here, back by that tall one, with top off. He does three, and then he waits.

U: It's knocking now.
T: I can't hear it.
U: Stand still.
T: I can't, they're right behind me.

T: I think I heard that knocking. Four, I think. Four and then a gap.
U: Before, it was three.

T: Have you heard that knocking any more?
U: No. Not since that Fortress came down.
T: Maybe that's what it was, then.

# keep
T: You could take a turn at keeping watch, you know.
U: I always watch.
T: I called you three times and you didn't say anything.

U: Wake up. Wake up! They're coming! I don't know how many, I heard feet, get up!

T: There's nothing there.
U: There was. By that stone. It was as big as you.
T: I think it was that stone.

T: I'll watch the first half and you can watch the second, if you like.
U: How do I know when it's half?
T: I'll tell you.
U: Then you are awake also.

# who
U: Which one is Chana?
T: The tall one. She did the gate, mostly, her and Nale, and you'd get in and you'd have to say who you were, and they knew who you were.

U: Jezrien is king. So he says where everybody goes.
T: Him or Ishar. It was usually Ishar.
U: Ishar is king also?
T: No.

T: Pailiah used to read to us if it was raining, whatever she'd got with her. I went to sleep, mostly.

U: And when you were sick, who did you go to?
T: Vedel. Everybody went to Vedel.
U: And if she is sick?
T: I don't remember her being sick.

U: You never say anything about Battar.
T: Don't I?
U: No.
T: I didn't know her that well. She was with Ishar a lot.

# count
T: I used to scratch one in every time they stood me up again. On the wall, about here, with a stone, and then I'd put the stone back so I'd know where it was.

U: And then you lost your place on wall.
T: I couldn't find the wall. I knew it was on the left as you came up from the water.

U: I know how many it is.
T: Don't tell me.

T: Is it more than a thousand?
U: You said don't tell you.
T: I know I did.

T: Start from the Shelf. Call that one.
U: Why there? There were many before.
T: I wasn't doing anything before.

# nine
U: Your nine, where did they go after?
T: I don't know, do I? I was here.

T: Vedel wanted to build a house. She'd picked the place and everything, it was by the sea somewhere, and she had me pace it out for her, because she said my legs were longer.

U: Me, I would be angry.
T: I know you would. You're still going on about that wedding.

T: Pailiah had this cough, all that last week. Vedel gave her some leaf for it, it didn't do anything.

T: Do you think they're all right, the others?
U: I don't know. How can I know?

# oath
U: When you took oath, what did you say to him, to Honor?
T: I don't know. Yes, I suppose.

T: My grandmother wouldn't have Honor's name in the house. There was nothing left where she came from.
U: He did this?
T: She said he did.

U: And you said yes.
T: Not straight off. I said I had to see to the horses.

# roof
U: Where did you learn this, to jump at people?
T: I used to go up on the roofs. I was nine or ten.

T: On the roofs you could get right across, if you knew where. From the tanner's to the mill, and you never touched the ground.
U: Why did you go to mill?

T: I came down off the roof on my feet, that was the funny thing. There was an old man going past and he clapped.
U: So you did it again.
T: Yes. I broke this wrist.

U: You never said about hat. It was on roof, and then?
T: I don't know what happened to it. It was my uncle's. I was at the bottom with my wrist.

# day
U: We could go home for one day. One day, and then we come back, and I would only look, I wouldn't talk to anybody.

T: There's got to be one of the ten of us down here or they all go up, that's all it is.
U: I am down here.
T: You're not one of the ten.

U: So one of others can sit here, for one day.
T: They've gone home. I'd have to go and get them, and if I could go and get them, well.

T: They go in at the Well and they come up in somebody's field. They came up all round a man once who was cutting his hay. There wasn't any hay after that, they'd trodden it all in.

U: Put stone on Well, and then we go.
T: I did put a stone on it, and they had it off again by the morning. You picked it.
U: I said other one.

T: The last time they got up there it took us eleven years to get them back down, and there was one we never found. He'll still be about somewhere.
U: You didn't tell me this.

# strap
U: It's slipping. Strap, and all of it. I'm going down on this side.

T: Is that better?
U: It's too tight now.
T: It has to be tight or it'll slip again.

U: You can't tie it like that. It comes off when you jump.
T: I'll put another turn on it.

U: Can you put me more to back?

T: That should do it. Tell me if it goes again.
U: It's already going.

# palm
U: What is with your hand?
T: I can't close it all the way.
U: Then use other one.

T: Can you see if there's something in it? At the back, here.
U: There is something black.
T: Right. Look away, then.

T: I got it out. It's just a bit of stone. I thought it'd be bigger, the way it was carrying on.

U: Is it better?
T: It's a bit better.

# sole
T: There's something in my boot.
U: Take it off, then.
T: Not here.

U: Why do you walk like this?
T: It's rubbing.

T: I'll have to do it without the sock.
U: You'll get it wet.

U: You left sock there.

# left
U: When I say left, which left do you think I say?
T: Yours. You're on my back, so you're looking the other way.
U: I turn it round for you! Before I say it I turn it round!

T: Is that what you've been doing all this time?
U: From first day.

T: You say left and I'll take it as my left.
U: That is what you do now!

# song
U: No, it goes down there, your song, in middle. You went up.
T: I always go up there.

T: How did it go, then, when it went down?
U: I don't sing.
T: Just that bit.
U: No.

T: There's another verse. I've only got half of it.
U: Which half?
T: The beginning.

# rain
T: It ought to be raining at home. It always does, after the harvest, and you've always got one field still to do.

T: Jezrien and I got caught in it once, out on the flat, no cover anywhere. We just ran. He was way out in front, he's got long legs, and he'd stop and look round and then go again.

U: It was good for me, rain. After, I was clean, and all little plants came out on me.

T: Do you think it's rained up there at all?
U: On me? It rains every day in summer.

# tooth
T: That tooth's back. It's the same one, it's got the same edge on it. I can feel it with my tongue.

U: Leave it alone.
T: I'm not doing anything.
U: You push it with tongue.

T: I might have it out again. I'd want some string, and something to tie the other end to that isn't you.

# boots
T: I owed a man for a pair of boots. Four, it was. No, five, he'd done the heels. I'd told him I'd be back at the end of the week.

U: He is not waiting for it.
T: I know he isn't.

T: They were good boots, too. Jezrien borrowed them, and I don't know what he did with them.

# guess
U: I am thinking of something. Ask me.
T: Is it a rock?
U: Ask properly! You have to ask is it big, is it small.
T: Is it big?

T: All right, I've got one.
U: Is it person?
T: Yes.
U: Is it Nale?
T: No.

U: Ask me again.
T: Is it a rock?
U: No.

# body
T: Is it the pot you're in, or the stone?
U: Stone. Stone is in pot.
T: So if I took it out and put it in my pocket.
U: Don't put me in pocket.

T: So what were you, a hill?
U: I am hill!
T: You're in a pot.

T: Were you a big hill?
U: I was normal hill.
T: I've only ever seen you in the pot.

U: There were frogs, on wet side.
T: On you?
U: On wet side, yes.

U: I was big. I could sit down in valley and see over both sides, and there was village, and road, and on other side only more of same.

U: In here I can't put my leg out.
T: You haven't got a leg.

U: There was goat who always stood on same place, right here! Whole day! I had forty places for goat, with grass, and he stood here!
T: I can't see where you're pointing.

U: There were steps on me also. People made them.
T: I never saw any steps.
U: You were never there!

T: How tall were you?
U: Who measures this?
T: Well, next to that wall, say.
U: Which wall?

T: Does it hurt, being in there?
U: It's small.
T: Can I do anything?
U: You can walk slower.

# shout
U: Look at this one! Go home! Go home, you!
T: He can't hear you.
U: He looked!

U: And you, with face! Yes! Who gave you this? Give it back!
T: Which one are you shouting at?
U: All of them. I go from left to right.

T: You don't have to shout in my ear.
U: Where else do I shout? This is where my pot is!
T: Well, shout the other way.
U: There is nobody other way!

U: You shout at one.
T: I'm no good at it.
U: Do it! That one, with knees!
T: Er. You've got, um. He has got big knees, hasn't he?
U: That was terrible.

# hill
U: I was biggest hill from here to sea! People came to look at me with food!
T: You said there was a bigger one.
U: That was ridge! Ridge isn't hill, ridge is only long!

T: What did they do, then, when they'd come and looked at you?
U: They sat. They ate egg. They said "what wind!" and went home.
T: Did you do the wind?
U: I did some of it.

U: One time king came to me. He wanted me lower, so he could see his one house from his other house.
T: What did you do?
U: I was hill! What does hill do? I stood there! He had forty men with shovels!
T: And?
U: They made hole.

T: Which king was it, with the shovels?
U: Small one, with ear.
T: What do you mean, with ear?
U: One! He had one! Are you listening or are you kicking that fellow?

# door
T: I got bitten on the eye once, on the lid here. I was carrying a door.
U: You dropped it?
T: I dropped it on Harl.

U: What was it that bit you?
T: Some sort of beetle. The door was full of them. I couldn't see out of it for about a week.

T: Harl wouldn't speak to me after that door. He'd a foot like a loaf. He used to get it out and show it to people.
U: He showed me.
T: You weren't there!
U: Somebody showed me foot!

T: If I get hold of whoever tied this strap I'll make him eat it. Look at that! That's four knots!
U: You tied it.
T: I never tie it like that!

# eels
T: First day off I get, I'm going to get a barrel and some eels, and I'm going to stand at the bottom of that road by the bridge and shout "eels."
U: You hate eel.
T: I don't have to eat them, do I?

T: My uncle did it, with the eels. He'd got four barrels by the end, and a hat. People came from right over the river just to shout at him, because they weren't eels, were they!

U: What were they, in barrels of your uncle, if not eel?
T: I don't know! He'd never say! He'd go "they're long and they're wet, what more do you want?"

U: When you do eels, I want to stand in front.
T: Of what?
U: Of eel shop! I shout and you do eels. Eels! Fat eels! You see? They'd all come!
T: They're all coming now.
U: Eels!

# thistle
T: There was this cook, Marrow, and he'd got it into his head you could eat thistles. All of it, roots and everything. He did them in a pot this big.
U: Can you?
T: No!

T: So we're all up on the wall being sick, from these thistles, and this officer comes along, lovely boots, and he says who's in charge here. And nobody was!
U: You were.
T: I was being sick as well!

U: And cook, with thistles? What did they do to him?
T: Nothing! They had him do it again for the other lot. He said we hadn't had the right sort of thistle.
T: He went on about it for weeks, he'd come up to you with one in his hand and go "now feel that."

T: I've had worse than the thistles, mind. I had a horse once, that was worse.
U: You ate horse?
T: I didn't know it was a horse! It was in a pie!

# mouthful
T: I had a bet on with Tam that he couldn't get a whole boot in his mouth.
U: And could he?
T: He got it in all right.

T: We had to cut the boot off Tam in the end. And it wasn't even his! He'd picked up the sergeant's.
T: So there's Tam with half a boot sticking out of his face and the sergeant going up and down the line in one sock, shouting.

U: Who got money, for boot in mouth?
T: What money?
U: From bet!
T: Oh. It wasn't for money, it was for who did the latrine.
U: So who did latrine?
T: We all did, once he'd found out about the boot.

U: One man sat on me and took off boots and went in water, and he never saw them again.
T: What did you do with them?
U: I had them! They were mine! I had whole tree full of boots!

# chicken
U: You shouted in sleep again. You said "not chicken."
T: I never.
U: Twice!
T: What chicken?
U: I don't know what chicken! I'm asking you what chicken!

T: I haven't slept since we got here.
U: You slept standing up. You leaned on that big one until he fell over.
T: I was pushing him!
U: You snored!
T: That's how I breathe when I'm pushing!

T: There was a chicken, now you say it. At my aunt's. It used to wait behind the door for you. I've still got a mark, look. Well, you can't see it, it's round the back.
U: I'm round back! I've seen it! I thought it was from spear!

U: You stand here with all these and you're afraid of chicken.
T: You never met it!
U: I'd sit on it.
T: You'd have to catch it first.

# name
U: What does it mean, Taln?
T: I don't think it means anything. There was an uncle.
U: One with hat?
T: No, the other side.

T: Say yours again.
U: Toa'uma'haliki'ka'amu'a.
T: Toa'uma'hali
U: Haliki!
T: Haliki, all right.

# other
O: The road's clear on the left. You could sit down for a bit.
T: Could I?

O: You could stop, you know. Only for tonight.
T: Stop what?
U: What, stop what? I was asleep.

O: You've done more than any of them did.
T: Don't talk about them.
U: I said there's thrower on right side. I didn't talk about anybody.

U: I said something to you when you were fighting.
T: You told me to sit down.
U: I would not say this. Did you do it?
T: No.

U: If I tell you to stop, don't listen to me.
T: What if you mean it?
U: I won't mean it. I would shout it, if I mean it.

O: It would be all right if you stopped.
T: What did you say?
U: I said mind your foot.
T: No, before that.

O: I'm so tired of this, Taln. Aren't you?
T: You don't get tired.
U: Who said I'm tired?

# after.horse
U: You don't remember horse? Your horse! Gray one! You talked about her whole day, I know her better than my own cousin!
T: I never had a horse.

T: Did I have a dog?
U: No. You had horse.

U: That gray horse, every morning you went to her first. Before you ate.
T: What gray horse?
U: Yours!

# after.nale
T: Who was it put my name down for this?
U: Nale.
T: I don't think I ever spoke to him.

U: You and Nale had argument about hay, it went on until morning, and he had list, and you had only, you said it's my hay and that's it.
T: Did we? I thought he did the law.

T: This man Nale, you keep bringing him up, and I keep thinking I owe him something. Is it money?
U: Hay.

# after.song
T: That's nice, that. Is there any more of it?
U: There's more, but you never sang it, you always had to go and do something.

U: You used to sing when you fed pot. It was same song every time, and you always coughed at same place.
T: That doesn't sound like me.

U: I sing it, and you tell me where it goes wrong. It goes down, down, then there's goat in it, then up again.
T: I'm not the one to ask.

# after.recruits
U: That one walks like Dob, with whole leg, like it's door.
T: Who's Dob?

U: You had thirty-six.
T: Thirty-six what?
U: Soldiers! With wrong names!

U: You had thirty-six, and then one went home on first day.
T: When was this?

# after.bread
U: Ash made bread for all of you, and it was black.
T: Was it burnt?

T: Ash, was that the tall one? I've got somebody tall, and they're handing me something, and I can't get any further than the hand.
U: That was Nale.

T: I've got a taste in my mouth like somebody's set fire to a loaf.

# after.sword
U: And then you told him sword was stolen. Two men took it, you said, on road by mill.

T: Kalak never gave me anything, did he?
U: He gave you sword and lock.
T: What did I want with a lock?

U: You had sword from Kalak, very good one, with little letters on it, and you dropped it in river and you said thief, thief. I wasn't there. But you told it like man who dropped it.
T: Well, it'd be no good now, would it. It'd be all rust.

# after.roof
U: You used to go up on roofs, when you were small.
T: I don't like heights, though.

T: Who taught me to do that, with the knees?
U: Nobody. You fell off roof.

U: You went up on roof for hat. You were small, and somebody threw it, and up you went.
T: I hope it was a good hat.

T: I was up there just now and my legs went. They've never done that, have they?
U: You were on roofs when you were small! All day! They had to throw your dinner up.

# after.rain
U: You ran in rain with Jezrien. He was first.
T: Jezrien ran?

T: Is that rain?
U: No, that's them, they come up road. You always say is that rain, and then you put hand out like that.

U: So Jezrien, he has long legs, he's in front, and you come behind with your boots full, and it's all coming down, and you two laugh like donkeys. No?

# after.pot
T: There's something on my back. It's warm, and it's going on at me.
U: It's pot! You have to feed it!

U: Did you feed pot? It's on your back! It's been on your back whole time!
T: I'll do it when we stop.

# after.name
U: Taln. Taln!
T: Are you talking to me?

U: Taln. It's you, Taln. I say it and you look behind you, there's nobody behind you.

T: If somebody asked me, I could say I've got it written down somewhere and I'd have to go and look.

# after.far
U: You didn't say about feet. When they start, you always say watch your feet, and I say I have no feet.

U: Talk to me about something. I don't care what it is, it can be beans, you know so much about beans.

T: Haven't we done this one?
U: Yes.
T: I thought so. Is it up and then across?

T: Sorry, who are you?
U: Toa'uma.
T: Have you been here long?

U: What did you do before you were soldier?
T: Was I a soldier?

T: Did I say thank you? Somebody gave me something, and I had it in both hands, and I think I just walked off with it.

U: I say it and you say if you know it. Hill, buckets, goat, man with bad ear, soup. Which ones?
T: Soup. And I've heard about a goat.

T: You were telling me something and I was listening, I was, and then that big one came over the top, and now I've only got the end of it. Something about a gate.
U: It was long one. I start again when it's quiet.

# after.oath
U: You did horses first, and then you said yes to him. I told you, if they ask you something say no.

T: Whose idea was all this?
U: You ask me? I came later.

U: He came when you had bucket in each hand, and he talked, and you didn't put buckets down, you told me that, and then you said yes with two buckets.
T: What did he want?

# after.boots
T: I think I owe somebody some money. It's been bothering me since we came in here.
U: Five. For boots.

U: They're yours, you made such big noise about them. Five, you still have to pay, he had shop by bridge, he had one eye.
T: They're good boots.

# fewer.begin
U: There aren't so many of them as last time.

T: Is that all of them?
U: Some stayed home.

U: Not so many came this time. What is wrong with them?

# again.begin
U: This is same place.
T: Yes.
U: We were finished with it.

T: Does it look the same to you?
U: That stone was bigger, I think.

U: We did this one.
T: Yes. Not very well, though.

U: You said we go on.
T: We will. After this.

T: Have I been here?
U: Yes.
T: I thought so.

T: Somebody's moved that.
U: Nobody moved it. You came from other side last time.

U: There are more of them this time.

T: It's all on the left here, if I remember.
U: Some is on right.

# more.begin
U: Did you sleep?
T: I don't think I did, no. I had a lie down, but there's that stone just there, I had it in my back the whole time.

T: Which way was it?
U: Straight. You see road? That way.

U: Do you have everything? You never have everything. Last time it was strap, and before it was other strap.

T: I'll go up the left first and have a look, and then if it's quiet I'll come back down the, no, I won't come back, I'll just go across.

U: I hear them. No, that was you. Now I hear them.

U: I want to be in front this time.
T: You can't be in front, I've got to see where I'm going.

U: Go slow this time. Last time I went round in here like bean, and I saw road, sky, road, sky, your ear.

U: Who is that, by stone? He was there just now, he had one arm up, like when somebody calls cart.

T: Have we got time to eat something? I wouldn't mind something hot. I wouldn't mind anything, there was a bit of that grey stuff.
U: No.

U: How many did you say? I had it, and then that thing went by and now I don't have it.

U: You go first?
T: I always go first. You're on my belt.

T: We should get going, I think. It's not going to get any better stood here.

U: Now where?
T: Left, I think. No, hang on, we've been left.

T: So he said if we went round by the mill we'd save half a day, only the mill had burned down and nobody'd told him, so we went straight past it and ended up at the sea.

U: And wall? Did you put wall back?
T: Some of it. The bit by the road. The rest wasn't really a wall any more by then, it was more somewhere you'd put a wall if you had the stones.

T: I'll hold you out in front, and you tell me if it gets warmer, because I can't feel anything in this hand since that business with the ice.

T: I'm only saying, if there's another one like the last one, I'd rather we didn't do the thing with the stairs again. It took me most of the way up to work out which way up I was.

U: He was very big man, he had two dogs, they had same name, and when he called one, both came, so he only ever called one. It was clever.

T: What you want to do with a gate like that is you take the pin out at the bottom first. Everybody starts at the top, because it's easier to reach, and then it drops on their foot.
U: Did it drop on your foot?
T: It dropped on Kalak's.

T: They used to give us this bread, I don't know what it had in it. Sawdust, some people said. I saw somebody mend a cart with it once, and it was still on there in the spring.

T: Ready?
U: No. What for?

T: It'd be about, let me think, it was the year with all the frogs. So that's before the bridge. And you weren't there yet, because I had that bag then, the one that leaked.

U: Man who built this did not like people. You go up, you go round, you go up again, and then there is wall, and he sits behind it and he listens to you being angry.
T: Nobody built this.

T: I've been thinking about it and I don't think it was the soup.
U: Good morning!

U: First I was hill and it was quiet, then they came with road, then with houses, then somebody dug well, and then it was all buckets, day and night, buckets, and somebody's aunt.

T: You know when you put your foot down for a step and there isn't one?
U: No.
T: No. Well, it was like that, only it was the whole floor, and I had a tray.

U: What did he say? He talked so fast. He said something with fish.
T: He said have we got the time.
U: No, there was fish in it.

T: Hold that. No, you can't, can you. All right, I'll hold it, and I'll hold you, and if anyone comes I'll just have to kick them.

T: There's a way of doing it where you don't have to bend down, my uncle did it like that, but he had very long arms. People used to come and look.

U: I had dream.
T: You don't sleep.
U: I had it anyway! There was door in me and you went in and out, in and out, and each time you left it open, and I said Taln, door, and you said yes yes.

U: How long have we been up?
T: Well, there was this one, and before that there was the one where you fell in the hole.

# more.fortress
T: Mind, there's bits still coming down. I had one of these go right down my collar once, and I was picking it out for a week.

U: There's one climbing out at back. He has no arms, let him go.

T: Is my ear bleeding? This one. It's gone all warm.
U: Little bit.

U: That took long time. I said back side, first thing I said was back side, and you did front, and then you did front again.

T: Hang on, I've got dust in my eyes.
U: They're coming from front. Turn round.

U: They have blankets in there. I saw one, brown one, when side came off.

U: You can stop hitting it now. It's down long time.
T: I thought I saw it move.

T: Which one was that?
U: What do you mean, which one?

T: I thought it'd be harder than that. I'd got myself all wound up for it, and then it just sat down.

U: What did it say, that Fortress, when it went? It said something.
T: That's only the stones going.

T: Was there anybody in it?
U: Not now.

U: It does it again! I heard it!
T: No, I think that's it, it's only settling.

T: Where's the rest of it?
U: Some is on road.

T: I had it a minute ago. I put it down when they came over the edge, and I thought, that's a good place for it, I'll remember that.

U: Six came from there. Then nobody. Then two, and one of them had no arm, so I don't know do we say two.

U: You are bleeding on me.
T: Where? Oh. That's old.
U: It's wet!

U: I liked other road. There was that stone like chair, and there was less of this smell, and it went down, and you don't like when it goes down.

T: I can't have been asleep, because I remember thinking, I mustn't fall asleep, and then it was light and somebody had gone off with my boots.

T: Not that one. The one next to it. No, sorry, you were right, that one.

T: She told me what it was called, and I said it back to her, and she laughed so much she had to sit down. So I never used it after that. I just pointed.

U: How long do we stay here?

T: You take the first lot and I'll have a sit down.
U: Ha!
T: I mean it. Five minutes.

U: There was well there too, but it was real one, with bucket. And every summer some fool goes down after bucket, and then you need rope for fool.

T: If I'd known we'd be here this long I'd have brought the other hammer, which is no good for hitting anything, but it's got a hook on the end, and you can hang things off it.

U: You have something on your back. No, higher. It has legs.
T: Is it one of theirs, or is it just some animal?

T: I don't mind the hitting. It's getting up again after, and there's always one of them that waits until you've got one knee under you and then he comes and leans on you.

T: You don't put salt on it, you'll have it running for a week. You put, oh, I forget, she had a word for it. It was yellow, and it stank, and you weren't to lie down.

T: Do you remember what we said we'd do if it got to this? Because I remember that we said something, and I remember where we were standing, and I remember I was eating.
U: We said go home.
T: No, it was more than that.

T: Whoever's got the key to that should be made to come and stand here.

T: So we've got that one done, and there's the one on the other side, or did we do that? I keep seeing it with the top off, but that might've been last time.
U: It has top.
T: Then it was last time.

U: That was good, with elbow.
T: That wasn't on purpose. I was trying to get my hair out of my eyes and he sort of ran into it, and then I thought, well, he's down now, I'm not going to say anything.

T: I'd give a lot for a chair. I'd give that hammer. I'd give the string and all.

U: You say "nearly there" since first stone. I counted. Nine times you said it, and once you said it when we were going other way.

T: Don't sing now. Don't. I know you want to, I can feel it buzzing through the strap, and I've got to think which of these is going to fall on me.
U: It's not song. It's that one, it falls.

U: Is it true they buried him with it?
T: Who told you that? No. They couldn't get it off him, so they had to make the box a funny shape, and then it wouldn't go through the door.

T: Where was I?
U: On your back.
T: Before that.

# more.held
T: I need to sit down. Not on that, that's one of theirs. Not on that either.

U: They go home, that one with foot also.
T: Let him.

U: Your hand is open again.
T: It's only the top of it. It does that when I hold on to something, and I've got to hold on to something, haven't I.

T: Somebody ought to have a look at that wall before the next lot. I'd do it myself, only I know what I'll find.

U: You can stop now.
T: I'm only getting my breath.
U: Then sit.

T: Where's everybody gone?
U: Behind hill. They'll come back.

U: Eat something. There's that thing from before, it's under cloth, it was soft and now it's not so soft.

T: I've got something in my shoe. It's been in there since the start. I'd have had it out, only you can't sit down and take your shoe off with that lot coming at you.

T: Did we get them all?
U: No. But they go. That big one goes also.

U: What is that on your foot?
T: Where? Oh. That's only ash.

T: We should've written down how we did that. I went left, and then something hit me, and then I don't know, it all went rather well, and I'd like to do that part again.

U: All of them! ALL of them! Did you see? That big one, he looked at you, he looked at me, and he thinks, which one first, and then boom, he is flat like, like, what is that called?
T: Bread?
U: No, thing under door!

T: Can we sit down now? I want to sit down on something that isn't somebody.
U: There is stone.
T: That moved.

T: My ears have gone. Say something. Go on, say something.
U: I SAID IT ALREADY! TWICE!

T: That's my good arm, too. The other one I can only do this with, look, and this, and if I do it like that it gets stuck and I have to go and push it against something.

U: Who is that one? He is not from today.
T: Don't touch him, he's been there since I first came. I always think I'll move him, and then I think, no, he's how I know where the path goes.

# more.closed
U: Are you hurt?
T: No. Well, a bit.

U: We had them, at big stone, we had them all in one place, and then you went to look at other thing, and I said what other thing.

U: Don't lie down here. They always come back to look.
T: I'm not lying down. I'm sitting, I've got my elbow on something.

T: They came in from the side. I'd got my back to them because of that big one, and I heard you, and I thought you were talking to him.

U: Get up, they come to look at you.
T: Let them look.

T: I had one hanging on my leg. I couldn't get back.

T: How many got in?
U: I stopped counting.

T: Which way did they come?
U: Over you. You were on ground, and they didn't go round.

U: Were you asleep?
T: No. I was on the ground.

T: I thought you were watching that side.
U: I watched! There was one, and I said, Taln, there is one, and you said, one's all right, and then it was not one!

T: It was going so well. It was going really well, and then I looked round to see how well it was going.

U: You were on wrong side of it.
T: I know I was on the wrong side of it! I couldn't get to the right side, there were about forty of them on the right side!

T: Give me a minute. I'm not upset, I've got something in my eye, and it's, I think it's actually a bit of him.

U: So. Again.
T: I'll need my boots first. There's one there. There was another one when I came down.

T: Next time we do it the way you said. I don't know what you said, I wasn't listening, but it had to be better than that.

# way.begin
T: We're doing all of them this time, one after another, and I don't want to hear about your lid.

U: Do you know how far it is, to your wall?
T: No. It's past the steps, I know that much.

T: Have you got everything?
U: I have pot. You have bag, and you have my cloth, if you didn't leave it by that stone again.

U: Why do we go down there again?
T: It's my wall.
U: It was there last time also.

T: If I go too fast you tell me, because I do that, I get going and then I've got nothing left for the end of it.

U: What do you do at wall when we come there?
T: Put one up, same as always, and then, I don't know. Come back.

U: So it's up, then over, then dark one, then one with steps, then your wall. I say it so one of us has it.

# way.watch
U: You didn't lie down. There was some time, after big one, and I thought now he lies down, and you did your strap, and then you did it again.

T: What was I doing?
U: You wanted to do your strap.

T: Is it my turn?
U: You had it already. I'll say when.

U: You slept just now. You were standing up, with eyes open, and I talked to you and I told you whole thing about well again.

T: I had the strap off and I was going to put it back on, and then I sat down, and now I can't find the other end of it.
U: You do that every time you sit.

# way.shelf
U: Don't stand there.
T: I've only just got here.

U: You went through again. It's third one, and they all have shape of you, with arms.

T: It was all right this morning, that bit. I walked right across it. I had you, and I had that bag with the, and it was fine.

U: I looked at this place last time and I thought, good, that's last time we look at it.
T: It's got a bit more wall than I remember.

# way.quiet_field
T: Which side are they on?
U: I don't know. I look out of same hole you put me in.

T: Can you hear anybody?
U: I hear you. You breathe loud.

U: Somebody is there. I don't know where, it's only smell.
T: Is it them, or is it me?

T: They were on the right before.
U: That was other place. Here they come from everywhere.

T: If you hear one of them, just say. You don't have to be sure.
U: I say it, and then it's wind, and you make that noise with your nose.

U: It was better when they shouted. Then you know where they are, and you know they're stupid.

# way.parting
U: That one was nobody, that one also nobody, and that one looked at you, so I thought, but he was also nobody.
T: Just tell me when it's somebody.

T: Did I get him? There was one just there, he had his arm up. I saw his teeth and everything.

T: There's nobody on the left, is there? I thought I'd ask, before I go and stand in the middle of somebody.
U: There is big one on left!

T: Was there somebody standing there, by the big stone?
U: Now? No.
T: Just before.
U: I didn't look.

U: I'll do it like this. If it's real one I shout, and if it's nobody I shout also but not so loud.
T: How am I supposed to, no, all right, do that.

# way.descent
T: Can you make it any brighter?
U: No. It's bright as it goes.
T: All right. I only asked.

U: There is step. There. No, little bit more. You found it.

T: I can't see my hand. Is there anything you can do about that?

U: Don't put me down here. Last time you had to look for me.

T: I'm going by the wall. As long as I've got my hand on it it's on my left, and if it's on my left it's the way down. I worked it out.
U: It was on other side before.

U: I put stone by stone, in my head, so I know way back. Big one, sharp one, one that sounds empty. And then you go other way.

# way.muster
T: Where's he gone, that big one? I'd only just called him, I'd told him where to stand and I turned round to do the next one.

T: Is that the same one as before?
U: No, that is new one.
T: He's got the same hat.

T: How many have I got?
U: Three. You had six when you asked first time, and then you talked to me about it.

T: They come up, they get about as far as that rock, and then that's it, that's all they've got. I can't get it out of my head that I'm doing it wrong.
U: You do it same as before.

# way.stair
T: Give me the other one, the one with the rocks.
U: Which one is with rocks? I'm in pot, I don't see what you have there.

T: What do you call that, when I go up and come down?
U: Jumping.
T: No, there was a name for it.

T: What's this one do? I don't want to push it if it's the one that goes off in your face.

T: What was he called, the one with the cough? He did the gate. Or he had a gate.
U: You don't mean cough. You mean tooth.

U: First it was stones, then it was green stuff, and now you only wave your arms.
T: I'm waiting for it to do something.

# way.count
T: Is it still full, the Well? I had a look when we came by, but there was that lot in front of it.
U: How would I know? I'm here with you.

U: Is it one more or two more?
T: What?
U: Places.
T: I've not been counting.

T: How much longer, do you think?
U: With that one? You did half. Maybe more than half.

T: I had it in my head this morning how many it was, and I said to myself, don't put that down anywhere, you'll only leave it there.

T: I'll do it now, and then I won't have to think about it. No. I'll do it after, or I'll only have to come back.

# way.held
T: That's that one. Come on. If I stop now I'll only stiffen up, and then you'll have to listen to it.

U: How many is that now?
T: Four. No, five, if you count the one where I fell off. We'll say five.

T: Have we been here before?
U: Yes.
T: Today?

T: My hand won't shut. It did before. I can get it to about here, and then I have to do the rest with the other one.

U: You go wrong way. I don't know which is right one, but that's where we came from, there's your blood.

T: Let me just do this strap. It's had two holes in it since that last one and it's always the wrong one that's nearest.

U: You have something in your back. It's long and it's black, and when you breathe it goes like that.

T: Did you say something?
U: I said they come from left.

U: Drink something. There was some in bag.
T: I had that. I had it before the steps, and I was going to say, and then I forgot.

T: I'm just going to stand here a second. I've got to get this boot off and see what's in it.
U: Do it quick. There's one looking.

U: I thought with that one, now he falls over, and you didn't, and then with next one I thought it again.

U: You left your belt.
T: No, I've got it here. That's not my belt. Whose is that?

T: I keep thinking it's about three more, and I thought that at the last one, and at the one before that, so I don't suppose it is.

U: Your mouth is open and nothing comes. You did that before also, by gates.
T: I was going to say something about my shoulder.

# way.deep
T: Uma.
U: What?
T: No, nothing. I thought you'd gone.

U: I asked you how is your arm. I asked it two times now.
T: Oh. It's all right.

T: Is he still behind us?
U: Who?
T: The man with the cart.
U: There is no man with cart here.

T: He's got to get down there first.
U: Who has?
T: Taln has.
U: You are Taln.
T: Yes. I know.

U: You are walking in circle. We passed that stone. That stone also.

T: Who's got the horses? Somebody's got to be with them.

U: Which leg is it?
T: I don't know. The one that hurts.
U: Lean on other one.

T: Uma, what comes after six?
U: Seven.
T: Seven. Right.

T: There was a man used to come round with eggs, and you'd hear him before you saw him, because of the wheel, and I could've sworn I heard that just now.
U: It's not eggs.

U: You said that already. You said it by steps, and you said it at last place, and now you say it to me like it's new.

T: Uma. Nine of the copper.
U: Yes, yes. And one of tin, and weigh it. I have all of it, you said it whole night.

# way.closed
U: You should have turned round. I said it, I said turn round, turn round, and you said yes, yes, and you hit that one who was already lying down.

T: They were through before I'd got there.
U: I said they were on that side.
T: You said a lot of things.

T: We'll have to go back up and start again, from the Shelf. It's all those stairs, that's what I'm thinking about.

U: How far did we get?
T: I don't know. Down past the steps somewhere.

T: I should have stayed by the Well. I thought, I'll just go up as far as that rock, and then there was one behind the rock.

U: I shouted left, and you looked left, and then you went right, and I want to know what you were thinking.
T: I thought I'd left a wall there.

# way.end1
U: Is he dead, that one?
T: I think so. Stay away from it for a bit. There was one I sat on once, and it got up.

T: Is that all of them?
U: I don't hear anybody.

T: I don't like how quiet it's got. I keep thinking I've put something down somewhere and walked off without it.

# way.end2
T: Which way's the wall?
U: Go past Well, and then more.

U: You're limping.
T: I'm not.
U: Up, down, up, down. I'm in pot, I know when you limp.

U: It's same way as always, past that stone with hole in it, and then you say it's not far, and then it's far.

# way.end3
T: How many's that, then?
U: I don't know. I count only mine, they're in here, on side of pot, I do them with little stone when you sleep.
T: You've got your own?

T: Have I got anything sharp?
U: You have nail. You put it in crack, by your knee, you said I'll put it here so I know where it is.
T: Oh, yes.

# way.end4
U: It's crooked. They all go little bit to right, from here to there, and then there it's where you had other hand.

U: Do it bigger.
T: They're all the same size.
U: So do it bigger!

# way.end5
U: It's long, this time.
T: What is?
U: Before they come.

T: I'm going to sit here a minute.
U: You sit on my strap. It doesn't matter. Sit.

# way.end6
U: You hear that?
T: Yes.
U: That's many of them.
T: Right. Where did I put the nail?
U: You have it in your hand.

U: They come, from side where we came in.
T: All right. Hold on, then.

# back.horse
T: She was gray, that horse. She'd got one white foot, this one here.
U: You never said about foot.

U: So now you remember horse.
T: Yes.
U: And I don't have to tell it any more.

T: She didn't like the wind. You had to stand on that side of her and then she'd eat, so I stood out there every morning for, what, two winters, so a horse could have her breakfast.
U: That's longer than you told it before.

# back.roof
T: It was my uncle's hat.
U: I told you it was hat.
T: You said it was mine.

T: I broke this wrist, you know, coming off a roof.
U: You told me.
T: Did I? I'd forgotten I told you.

T: I only went up after it because he was standing there in the road with no hat on, my uncle, holding his head like it'd come off.

# back.sword
T: I ought to have told Kalak about that sword.
U: Now you remember it!
T: It's been in that river all this time.

T: I held the screws for him, when he put that lock on. He'd say, screw, and I'd give him one, and it was always the wrong one.

T: I told Kalak somebody took it, and he went round asking people. He was at it for about a month.
U: You're bad man.
T: I was going to tell him.

# back.bread
T: Ash was the short one.
U: I know this.
T: You told me she was the tall one.

T: I could eat some of that bread now.
U: It was black!
T: I know it was.

T: We all said it was very good. Then Nale asked for another bit, and I looked at him, and he'd got the first bit up his sleeve.

# back.recruits
T: I've got nearly all of them now, the names. There's one I can't get. He'd got a blue scarf, and he was always asking what time it was.
U: Edrin?

T: Dob! Dob couldn't march.
U: Yes.
T: I've been trying to think of that.

T: Harl, Dob, Mett, the two brothers, Edrin, the one with the ears. That's as far as I get before I go wrong, and it's always after the ears.
U: Do them when you run. It's good for your breath.

# back.nale
T: It was about the hay, me and Nale. He had a point, actually, about the hay.

U: Why do you smile?
T: I was thinking about Nale and that cow. I did tell you about the cow, didn't I? I'll tell you when we've done these.

T: What he said was, you don't put it in wet, whatever anybody tells you, because it gets hot in the middle. And he's right, it does. I burned my hand on it once.

# back.boots
T: Five, I owed him.
U: I know.
T: I would like to pay him, you know.

T: They pinched a bit, those boots, to start with. You had to wear them in, and I'd just about done it.

T: I went past his door on the way out, and he was sitting there, and I thought, I'll do it on the way back.

# back.song
T: It does go down there.
U: I said!
T: No, you were right. It goes down and then it goes up.

U: Sing it, then.
T: When they're gone.

U: Now you sing it too fast.
T: She sang it fast. She had the washing to get in.

# back.rain
T: It was coming down so hard you couldn't see your hand. We thought it was very funny, I don't know why.

T: I was trying to think what was so funny, that time in the rain with Jezrien. I can't tell you. You'd have to have been there.

# back.oath
T: I said yes, didn't I?
U: You said all right.
T: All right, then. I knew it was something like that.

T: He didn't even sit down, you know. I said all right, and he went off to tell the others, and I went back and finished the horses.

T: There was a boy holding the other horse the whole time we were talking, and he never said a word, and I've been trying to think what he was called.

# back.name
T: Taln.
U: What?
T: I was only saying it.

T: You can call me by it, if you like.
U: I did call you by it! All this time!

# shelf.begin
T: Don't stand about where you land. It goes out from under you.
U: I know this. I was there also.

T: Which way do you want to go?
U: You ask me?
T: I went left last time and I didn't like it.

U: Move your feet!
T: I've only just come down.
U: Yes, and it is cracking, move!

T: All right, it's the thin stuff again, so if I put my foot through it don't shout in my ear like you did, just say which side.
U: I shout because you don't hear. Last time I said it three times, and you said what, and then you were already in it.

U: There's crack here from before. That one is yours, I know it, it has two ends like that, you came down by that rock and you swore.

# shelf.fortress
T: Is there anyone still in it?
U: Two. They're coming out on other side.

T: That's that one. Where's the big one got to?
U: He's at far end. He didn't move.

T: Is it meant to keep sliding like that?
U: It is on ice. It goes till something stops it, and down there I don't see anything, only that one who is looking at it.

U: You have piece of it in your hair.
T: Where? No, that's, hang on, that's not off the Fortress, that's been in there since I don't know when.
U: Take it out, it's looking at me.

# shelf.held
U: I said go!
T: I did go.
U: You went left!

T: Was that the last one?
U: There's one sitting by rocks, but he isn't doing anything.

T: I'm going to stand here a minute. No, not there, it's gone there. Here.

U: My pot is full of ice. It came in at top when you landed on your back, and now it goes round when you walk.

# shelf.closed
T: What got past us?
U: Ones on left. You were busy with stone, and they walked round you.

T: I jumped too early.
U: You jumped on nobody. They were not there yet.

T: I thought if I came down on the big lot first I'd have time to get round to the others. And then the floor went, and I was down there looking up at them going past.
U: So next time other ones first, and then big ones, and you look where you put your feet, and you don't do that thing with your arms.

# watch.begin
T: There won't be a break tonight, I shouldn't think, so if you've got anything loose in there you want to see to it now.

T: Where did I put the pot?
U: You have it on.

U: You didn't sleep again.
T: I did. A bit.
U: When?

U: If you close your eyes I sing.
T: You only know the one, and it's got no, it just goes on, it's that same bit, and then at the end you start it again.
U: That's how it goes. It's long hill.

T: What I used to do was hold a stone, and when you drop off it lands on your foot. That works about twice, and then you get so you can sleep with a stone on your foot.

# watch.fortress
U: Are you awake?
T: Yes.
U: You stopped moving.

T: Was that the last of them?
U: No, there's more on road.

T: I shut my eyes for that. Only when it came down, there was dust. Don't count that.

U: That was fourth time you asked me if it's morning.
T: Well, is it? No. No, it isn't, there isn't one here, I know that.

# watch.held
T: Is that the lot?
U: For now. Sit, before you fall on me.

T: Don't let me lie down. If I lie down you'll have to shout for about an hour, and there's nobody else here who's going to do it.
U: You can sit. If you put your back on that flat stone, and your head can't go to left because of strap, then I think you can sit.

U: You talked whole night to that plant, and it's plant, it doesn't know what's quartermaster.
T: I had to talk to something. You'd stopped answering.

# watch.closed
U: You stopped. I saw it, you stood there and you did nothing.

U: You went to sleep standing up.
T: I didn't.

T: I had my eyes open, I'm nearly sure I did, and I remember the first ones, and after that it's you shouting.

# gates.begin
U: They come through three gaps, and one is always shut. You see it when you're there, it glows purple.

T: Kalak would've put the wall further back.
U: So put it further back.
T: I haven't got the stone for it.

T: Shout when they move the gate.

T: Which of them's shut?
U: Wait. I can't see past you.

U: Listen. That's gate. They change it. Wait, it didn't stop yet, it's still going, now. Now it stopped.

U: I hear them move it. It goes like when somebody drags cupboard over your head, and then they stop, and then again.

T: If I put one across here and another one, no, that's no good, they'd only come round by the end. All right. One here, and I'll see.

# gates.fortress
U: Fortress is down!
T: Yes, I saw. Who's that still in it?

T: See if the wall's still up, will you?
U: It's up. It lost some off end.

T: Can I use any of that? It's decent stone, some of it, if you knock the black off.
U: Take that long one. No, under it. It has crack in it, but it only goes half way, and if you put it with that side down nobody sees.

U: Now they have only wall left, and one who runs round behind it and doesn't know that rest of it is down.

# gates.held
T: I thought that end was going to go, where it leans.

T: Whoever built that wall can't have liked the job. I had my shoulder on it a minute ago and half the top came down my neck.

U: You can put your stones back now.
T: Back where? They came from all over. That one's from right down by the Well.

# gates.closed
U: They changed it when you had your back turned.

T: Which one did they come through?
U: Middle, and then all of them.
T: All of them?

T: I'd got one too many on this side. I kept thinking I'd move it, and then there was always somebody in front of me.

# quiet_field.begin
U: I knew somebody from this hill.
T: Not one of these?
U: No, no. He was from other side of it.

T: What do you think of this stone?
U: Too soft. Try next one, by path.
T: This one?
U: Other side of path!

T: They'll come from any side here, so I want you looking behind me, and not up, and not at whatever it was last time.
U: It was moving! It was moving and it was white, and then it was behind that stone, and I still don't know what it was.

U: These ones you call, do they know me?
T: I don't know. That one there keeps walking into me, so he might think I'm somebody.

# quiet_field.fortress
T: How many have we got left?
U: Four.
T: Is that all?

T: Get them back in a line.
U: You tell them. They don't listen to me.

T: Was that us? I was over by the, I had my back to it, I was telling the tall one where to stand.
U: It was us, and hounds. Hounds did most of it.

U: They all run to look at it. Nobody stands where you put them, and that small one is climbing on it.

# quiet_field.held
T: You can tell them to stand down.
U: They don't understand me.
T: I thought you spoke the same.

T: I never know what to say to them after. They all stand there and look at me, and then I look at the wall, and then they're gone anyway.

# quiet_field.closed
T: Didn't anyone see them coming?
U: I saw some. I thought it was same ones as before.

T: I was looking at the wrong lot. I'd got that one line lovely and straight, and behind it they just came down the road.

# parting.begin
U: Some of them aren't there. You go right through.
T: Which ones?
U: I don't know. Hit them.

U: That's Kalak!
T: It isn't. Don't look at him.
U: He's waving to us.
T: I know he is. Come on.

U: How do I know which ones?
T: They've got no shadow. Or, no, that's not how I do it, I go by the feet, but you can't see the feet from down there, can you.
U: I see your belt, and I see somebody's knee.

U: I counted forty, and then I counted again and it was nineteen, and nobody went away.

# parting.fortress
U: That was real one. I felt it.
T: Where did the others go?
U: What others?

T: I went right through that one. He's not there.
U: That big one is there.

T: That was a real one. I've got a splinter.
U: Show me. No, other hand, I can't see that side, turn round, now I see only your elbow.

# parting.held
T: I made it nine, at the back there. Did you see them?
U: No. I didn't see anybody.

U: You said good evening to one of them.
T: Did I? He'd got his hat pushed back. I thought it was, well, I don't know who I thought it was. I thought he was coming to tell me something.

# parting.closed
T: I let one walk right up to me. I thought it was Jezrien.
U: It didn't look like Jezrien.

T: He waved, so I waved.
U: And then?
T: And then he hit me.

T: I kept hitting the ones that weren't there. You get your whole weight behind it and there's nothing, and you're on your face, and the real one's gone by.
U: You hit one of them four times. I said it isn't there, and you said it is, and you went back and you hit it again.

# descent.begin
U: There are steps here. Go slow.
T: How many?
U: I don't know. I can't see them also.

T: How far is it?
U: To bottom? We did it in half day last time, but you had rope.

T: Hang on, I've lost the wall.
U: It's by your hand. Other hand.

T: Is this the edge?
U: No, edge is more to left. Put your foot out.

U: You have light on wrong side. I see my pot and that's all, and I know how my pot looks.

T: There was a landing about here, with a bench or a, it might've been a log. I put something down on it to do my boot up, and I never went back for it.
U: Now you want to look for it?
T: No. If we go past it.

# descent.fortress
T: Did it come down?
U: I heard it come down. Don't go and look, there's edge there.

U: It goes down long time. I still hear it. Now it hit something. Now it goes again.

T: Can you see if there's any more of it up there? I don't want to go all the way back up and find half of it still standing.
U: I see dark, and then there's bit that is more dark, and that could be it, or it's rock.

# descent.held
T: What's this on my hands?
U: I don't know. Wipe it on wall.

T: Is there another way up?
U: You ask this now?

T: Every time I stop I think there's one more step, and I put my foot out, and it jars right up to my teeth.

# descent.closed
T: Where did they get past us?
U: On stairs. You were below, and they went over you.

T: I heard them go by, on the other side of that wall, and I was feeling about for a way through, and all I found was a sort of shelf.

# muster.begin
T: They won't last here. I'll have to keep more of them coming.
U: How long do they have?
T: About long enough to walk over there. Some of them do it twice, I don't know what it is, whether they walk quicker.

U: One of them asked me something. It was hill talk, I only know little bit.

T: I say the same thing to each lot, stay by me, don't run, and by the time I've got to don't run they've run, or they've gone.

U: That one was here before. I know him, he has ear like that. Why does he look at me like he never saw pot?
T: He hasn't. It's a new one.

# muster.fortress
T: Who's left?
U: Nobody. That tall one got as far as door.

T: Who did that? One of mine did that. I want to know which.
U: That one. No, he went out just now. There, where there's bit of smoke.

# muster.held
T: Can we get the same ones up again, after?
U: Those? No, they're finished. We take others.

T: That last one was still doing his strap up. He'd got it twisted, and I was going to go over and show him, you have to go round the back with it.

# muster.closed
T: I sent them out too far.
U: You always send them too far. You did it with last ones also.

U: You stood and you looked how they go. You should look at road.
T: I know. I was, they sort of look down at their hands first. I hadn't seen it from that close.

# stair.begin
T: What do you call it, the one with the spikes? They come up, out of the ground, and you sort of go like that with your hand.

T: Which one's this?
U: Which what?
T: This, that I've got in my hand.
U: I don't know, I can't see your hand.

T: I had it a minute ago. It goes in the ground and it's got a, you pull it. You pull it and they fall over.
U: You had it. You had it just now, it was in your hand, I saw it, and then you said what's this, and now it's other one.

U: What am I called?
T: Don't start that. You're you, you're in the pot, you're from that hill with the, with the goats on it.
U: What goats?
T: There were goats.

# stair.fortress
T: What was that we just knocked over?
U: Fortress.
T: Fortress. That's right.

U: Watch your feet, there's bits of Fortress all over, and some of them are pointy, and I know how you walk.

T: That's the thing down, the tall thing, with the eye in it. What comes after that?
U: Big one. It sits there. You hit it, it gets up, and then you hit it more.

# stair.held
T: What's this place called?
U: I don't know.

U: You did whole thing with your left hand, because other one had wrong thing in it and you didn't want to put it down.

# stair.closed
U: You called me Kalak.
T: I'm sorry.
U: Don't be sorry. Get up.

U: I said use other one!
T: It wouldn't come.
U: What do you mean, it wouldn't come?

U: You called me Kalak again.
T: Sorry.
U: I don't look like Kalak!

T: I knew what to do, I'd got it all worked out, and then it was a different one in my hand and I stood there looking at it.

# count.begin
T: Is the Well all right?
U: I can't see it from here.
T: No, nor can I.

T: This is my wall. Look, all this is mine, from here along.
U: And who did these?
T: I did.
U: No, these here. They go other way.

T: How's the Well?
U: It's lit. More than that I can't tell you.

T: Don't tell me how many there are. I can hear you doing it. You go quiet, and then you start again from the left.

U: Somebody cleaned this bit of wall. Look, it was full here and now there's nothing, and here it starts again with small ones.
T: I ran out of room, so I rubbed some off. I think it was the early ones.

# count.fortress
T: How many's that?
U: Today?
T: Yes, today. I don't want the other one.

T: I used to put those up as well, a square for one of those. And then there was a bad stretch, I don't know, and I stopped doing squares.
U: There's one by door. It has roof on it.

# count.held
T: Have you got anything sharp? I want to put one up.
U: There's nail. It's where you left it.

T: Where's that nail?
U: In wall, where you left it.
T: Which wall?

T: Lift me up a bit, I want to put it up there where there's some, no, what am I saying, you can't. I'll stand on this.

# count.closed
T: Put one up anyway.
U: But you didn't Hold it.
T: No, but I was here, wasn't I?

U: I thought it was still good.

U: It's dark. I can't see your wall, I can't see you, I only hear you scratching.
T: I'm nearly done. This bit's hard, it always goes off to one side here.

# behind
U: Why did you go after that one?
T: Which one?
U: That fat one, with rocks. You ran right past Well.
T: He was going to throw.
U: So let him throw! There were twenty of them behind you.
T: I didn't see them.
U: I told you. I was shouting.
T: I heard you shouting. I didn't hear what.
U: I said behind you!
T: All right. Next time I'll look.
U: Next time they're in Well already, and we do it all again.
T: I said all right.
U: I'm only telling you.
T: I know. You've told me.
U: Are you angry now?
T: No.
U: You sound angry.
T: I'm out of breath.
U: Then sit down for one minute.
T: I can't, there's more coming.
U: Where?
T: I don't know. They'll be here in a minute.

# thanks
U: You never say thank you.
T: What for?
U: For shouting! I shout whole day, behind you, on left, look out. And what do I get?
T: Thank you, Toa'uma.
U: Now you say it. Now I don't want it.
T: What do you want me to do, then?
U: Say it when I do it!
T: I'm a bit busy when you do it.
U: It's two words!
T: I know how many it is.
U: You see? This is what I mean. You are rude man.
T: I'm sorry. What do you want, do I say it every time?
U: Not every time. When it was close one.
T: They're all close ones.
U: No. That one with bag, he was slow.
T: All right. Thank you for that one before.
U: Which one?
T: On the left, with the arm.

# scared
U: I'm scared, Taln.
T: What of?
U: Of them! What do you think? There's so many this time.
T: There's always a lot of them.
U: No, this is more. When they all come I can't even see ground!
T: Don't look, then.
U: How can I not look? I'm hanging on you, I have to look where you look.
T: We'll be all right. We did it last time, didn't we?
U: Last time you fell down!
T: And then I got up again.
U: Please don't fall down this time.
T: I'll do my best.
U: Promise me.
T: I can't promise you that, Toa'uma. I'll try, all right? I'll really try.
U: All right. Go, then. Quickly, before I think about it.

# wound
T: Can you see my back from there?
U: Some of it.
T: Is it still bleeding?
U: I don't think so. Turn round. Little bit, yes, at bottom.
T: Does it look bad?
U: I don't know. It's red.
T: It doesn't hurt much.
U: Then why do you ask me?
T: Because I can't see it.
U: Put something on it.
T: I haven't got anything. I used it on my arm.
U: Take it off arm, then.
T: The arm's worse.
U: Show me arm. No, I can't see, it's too dark.
T: Never mind. It'll do.
U: You should wash it.
T: What with?

# right
U: You should go left next time.
T: Why left?
U: Because there's nobody on left!
T: Well, no. They're all over there.
U: This is what I'm saying! You want to go where they are?
T: Somebody has to.
U: Then go, go, what do I care. I'm only one in pot.
T: Are you finished?
U: No! I'm not finished! I think this is stupid!
T: You think everything's stupid.
U: Not everything. Only you.
T: Well, thank you very much.
U: You're welcome.

# laugh
U: Why are you laughing?
T: I'm not.
U: You are! I can feel it, everything shakes in here.
T: It's nothing. That one fell over by himself.
U: Which one?
T: Back there. He was running at me and he just fell over. I didn't even touch him.
U: I didn't see it! Why didn't you tell me?
T: I was busy.
U: What did he do then?
T: He got up and looked round to see if anybody saw.
U: No! He didn't.
T: He did, I swear.
U: And you tell me now? Now he's standing up, he's like all others!
T: I'll shout next time.
U: What do you shout?
T: I don't know. That one's fallen over.

# bump
U: You hit me on wall again.
T: I'm sorry. Are you all right?
U: No! It hurts!
T: It can't hurt. You're a stone.
U: I'm not stone. I'm in stone!
T: All right. Where does it hurt?
U: Everywhere!
T: I'll be more careful.
U: You said this before.
T: I do try, Toa'uma. There isn't always room.
U: So jump other way! Jump forward, not back.
T: I can't always choose.
U: Who chooses, then?
T: Whoever's hitting me, mostly.
U: Then hit him first.
T: That's what I'm trying to do.

# quiet
U: Say something.
T: What?
U: Anything. It's too quiet.
T: I can't think of anything.
U: You talk whole day and now you can't think of anything?
T: You talk all day. I just answer.
U: So answer.
T: Answer what?
U: I don't know. How are you?
T: I'm all right. My arm hurts. How are you?
U: I'm bored.
T: They'll be back in a minute.
U: I don't want them back. I only said I'm bored.
T: Well, what do you want, then?
U: I want that you say something!

# eat
T: I'd like something to eat.
U: You don't need to eat here.
T: I know I don't. I'd still like it.
U: What would you eat?
T: Bread. I don't mind. Anything hot.
U: I never ate anything.
T: Never?
U: I was hill. What would I eat?
T: I don't know. What did you do all day, then?
U: I was hill.
T: Yes, but what did you do?
U: I looked. People came up, and goats, and they went down again.
T: Did you like it?
U: I didn't think about it. I like it now, when I think about it.
T: I'm sorry they took you out of it.
U: You didn't do it.
T: No, but I'm sorry.

# climb
U: You know how big I was?
T: You've told me, yes.
U: I was very, very big.
T: I'm sure you were.
U: You don't believe me!
T: I do. You were a hill. Hills are big.
U: Not all hills. Some hills are nothing, you walk over them and you don't even notice. People got tired on me! They had to sit down!
T: I bet I could have climbed you.
U: You? With your leg? Never.
T: My leg was fine then.
U: I'd like to see that. You'd be crying before you got to trees.
T: I didn't know you had trees.
U: Of course I had trees! What do you think I was, desert?
T: All right, all right. I only asked.

# sleep
U: You should sleep now.
T: Not yet.
U: It's quiet. When do you want to sleep, when they come?
T: I'll sleep in a bit.
U: You said that before.
T: When did I say that?
U: Before. At last place.
T: I did sleep at the last place.
U: You sat down. I was listening. You didn't sleep.
T: Well, I closed my eyes.
U: I can call you if they come.
T: You were asleep yourself last time.
U: I wasn't asleep. I was quiet.
T: All right. Wake me if you hear anything.
U: Yes.
T: Anything at all. Not only the big ones.
U: Yes, yes. Lie down.
T: I'm fine sitting.
U: You will fall over.
T: I won't.

# out
U: I want to get out of here.
T: Out of the pot?
U: Yes.
T: I can't do that. I've told you.
U: Did you try?
T: Yes. Twice, when you first came.
U: You could try again.
T: If I break the stone I don't know what happens to you.
U: Maybe I get out.
T: Maybe. And maybe that's the end of you.
U: You don't know that.
T: No, I don't. That's why I'm not doing it.
U: It's not your stone.
T: It isn't yours either.
U: I'm in it!
T: I know you are. I'm sorry. I don't know what else to do.
U: Don't be sorry. I was only asking.
T: Do you want to be put down for a bit? I could put you on the wall there.
U: No. Carry me.

# after
T: What would you do if you got out of here?
U: I'd go home.
T: And then what?
U: Nothing. I'd sit there. What would you do?
T: I'd have a bath.
U: And after bath?
T: I'd go and see the others. See how they are.
U: They would be surprised.
T: I expect so. Some of them might not want to see me.
U: Why not?
T: Well, what would they say?
U: They'd say thank you!
T: I don't want them to say thank you. I'd like to sit down and have something to eat with them.
U: And me? I'm there on my hill and nobody comes?
T: I'd come up and see you.
U: You promise?
T: Yes. If you tell me where it is.
U: I told you where it is! You never listen.
T: Tell me again, then.
U: It's two days from sea. There is river, and after river it's me.

# cold
T: Are you warm enough back there?
U: I'm stone.
T: Yes, I know, but are you?
U: I don't know. Warm enough for what?
T: I could put the cloth round you.
U: What cloth?
T: The one I've got round my hand.
U: It's full of blood!
T: It's dry.
U: I don't want it. You need it for your hand.
T: My hand's all right.
U: Show me.
T: It's all right, Toa'uma.
U: You always say this and then you drop things. You dropped me!
T: Once.
U: I rolled! I rolled and one of them looked at me.
T: I picked you up again.
U: After! First you hit him.
T: He was standing on you.

# under
U: Don't go down there again.
T: Down where?
U: Under. Under ice.
T: I have to go under. It's quicker.
U: I hate it.
T: What do you hate about it?
U: It's all on top of me! There's whole ground up there and it's sitting on my head.
T: I'd have thought you'd like it.
U: Why would I like it? I was always on top! There was wind.
T: I'll be quick, then.
U: You're never quick. Last time you were so long I thought you stay there.
T: I've got to see where they are.
U: Look from here!
T: I can't see all of them from here.
U: Then tell me before. Say "now", and I won't look.
T: All right. I'll say it.
U: And when you come up you don't jump.
T: I can't promise that.

# hold
U: Show me how you hold it.
T: Hold what?
U: Sword. How did they teach you?
T: What do you want with a sword?
U: Nothing. I want to know.
T: Well, you've got your right hand up by the guard, and the other one down at the end.
U: Like this?
T: I can't see what you're doing.
U: I can't do anything, I have no hands. Say how it goes.
T: Right. Well, don't grip it too hard, or your arms hurt.
U: And then?
T: Then you keep your elbows in, and you don't look at the blade, you look at the other man. No, not his face. His chest.
U: Can you do it with one hand?
T: If you have to. It's heavy.
U: Then you could hold me in other one.
T: What would I do that for?
U: So I can see! I'm behind you all time. I see your hair.
T: I'd drop you.
U: You wouldn't drop me.
T: I would, if one of them jumped on me.

# place
T: I think we'll stand over there this time.
U: Where?
T: By that long stone, on the left of it.
U: No. Not there.
T: What's wrong with it?
U: Wind comes through there.
T: There isn't any wind.
U: There is. I'm telling you.
T: I can see both roads from it.
U: You can see both roads from here.
T: Not if I'm looking at you.
U: So don't look at me! Nobody asked you to look at me.
T: Toa'uma, I've got to stand somewhere.
U: I know. I only say, last time we stood by long stone and it was bad.
T: That was a different stone.
U: It was long.
T: They're all long.
U: Do what you want, then.
T: I'm going to go and have a look at it.
U: Go and look. You'll see, it's windy.

# wash
T: I need a wash.
U: What's wash?
T: You get in some water and get the dirt off.
U: Why? It comes back.
T: Because it itches. It's all down my neck.
U: What is?
T: I don't know. Bits of them.
U: I have bits too.
T: Where?
U: In pot, at bottom. You turned over and it fell in.
T: Why didn't you say so?
U: I said it! You said, later.
T: I'm sorry. Hold on, I'll tip it out.
U: Not me! Don't tip me out!
T: I'm not going to tip you out. I've got my hand on you.
U: There's still some.
T: Where?
U: Left. No, my left.
T: I don't know which way you're facing, Toa'uma.
U: Up! I'm always facing up.

# early
U: Why don't we go there now?
T: Go where?
U: To them. Before they come here. They're all in one place.
T: Because then there's nobody here.
U: So? Who comes here, if we're hitting them there?
T: The ones you don't see.
U: I see all of them.
T: You said that the time before last.
U: That was one! One got past me!
T: It was more than one.
U: One, and then some others.
T: I'd rather wait. I know what they do when they come up this road.
U: I don't like waiting.
T: I'd have thought you were used to it.
U: I am used to it. I don't like it.
T: Sit still for a bit. It won't be long.
U: You say this and then it's long.

# orders
U: Who decides?
T: Decides what?
U: When we go. Which way. It's always you.
T: Well, I've got the legs.
U: And what do I have?
T: You've got good ears.
U: So I should decide when I hear something.
T: You do. You shout and I turn round.
U: Not every time.
T: Nearly every time.
U: Last time I said two behind you, and you went on hitting that one.
T: I had my foot on him!
U: I said two.
T: I know you said two. What did you want me to do, let go of him?
U: Yes!
T: Then I'd have had three.
U: You should tell me this, then. You say, "I heard you, I have foot on him."
T: There isn't time to say all that.
U: Then say "foot".
T: Foot.
U: Yes. Then I know.

# tell
U: If it gets too much, will you tell me?
T: If what does?
U: This. All of it. If you can't any more.
T: You'd notice.
U: I don't want to notice. I want you to tell me.
T: Why, what would you do?
U: I don't know. I'd talk to you.
T: You're always talking to me.
U: I'd talk more.
T: All right.
U: No, say it properly.
T: I'll tell you.
U: Before. Not after.
T: I might not know before.
U: Then I'll ask you.
T: When?
U: Always! When you're quiet.
T: I'm often quiet.
U: Yes, and I don't like it. What is it now, why did you stop?
T: I've got something in my boot.
U: In boot?
T: A stone, I think. Hang on.

# over
T: I'd like to know what's behind that thing.
U: Which thing?
T: The big one, over there.
U: More of this.
T: You don't know that.
U: It's all ground. What do you think is there?
T: We could walk over one day and have a look.
U: And who stays here?
T: When it's quiet, I mean.
U: It's never quiet that long. They'd come when you're half way.
T: Then I'd run back.
U: You don't run so well now, with leg.
T: My leg's all right.
T: It's only that I've been looking at it the whole time.
U: So look at something else.
T: There isn't anything else.
U: There's that stone.
T: I know that stone.

# home
U: Where are they now, other nine?
T: I don't know.
U: But what do you think?
T: At home, I should think.
U: Which home?
T: I don't know, Toa'uma. Wherever they like.
U: Are they all right?
T: I think so. They ought to be.
U: And they know you're here?
T: Yes. They know.
U: Did they say something to you, before?
T: No. I was down here already.
U: Then how do you know they stayed?
T: Because nobody else is here.
U: And you're not angry.
T: No.
U: I would be angry.
T: I know you would.
U: I'd be very angry!
T: Keep your voice down.

# dream
T: I had a dream just now.
U: You slept? When did you sleep?
T: Only for a minute. I was at home and everybody was there.
U: Who's everybody?
T: My mother, my uncle. All of them. They were having supper.
U: And you?
T: I was standing at the door, and nobody told me to come in.
U: Why not? That's not nice of them.
T: I don't think they knew me.
U: Of course they knew you! You're their son!
T: It was only a dream.
U: I don't like this dream. You should have different one.
T: I'll see what I can do.

# stop
U: Why do we do this?
T: Do what?
U: This. We stand here and we hit them, and then more come.
T: Because if I don't, they go up there.
U: And if you stop for one hour?
T: They'd all be through in an hour.
U: How do you know?
T: I've seen how fast they go.
U: Half of hour, then.
T: No.
U: You need to stop some time. You can't do this for always.
T: I know I can't.
U: So when?
T: I don't know, Toa'uma. Not today.
U: You said this yesterday.
T: Did I? Well, not today either.

# eleven
T: That's the hill with the hut on it.
U: There's no hut.
T: No, well, there was one. We kept the rope in it.

T: That field's where the barley was, only you couldn't get it in. You'd get it up so high, and then there'd be a lot of them through it, or us.
U: Or storm.
T: Yes, or that.

U: What did you eat there?
T: What they had. There was a fellow with a cart who did crab, and there was some sort of a cake.

U: Where did you sleep?
T: That barn. No, not that one. It's burnt, the one I mean.

# eleven.begin
U: Which one is this?
T: Eleven years, this one. It's somewhere about the sixth, I should think, or the seventh.

T: Get in behind that rock when it starts.
U: Which rock? There's nothing here, only rocks.

# eleven.fortress
T: There's a dog used to live under that one. Brown thing. You'd go past with your dinner and he'd come out and just walk along next to you.

T: That had another floor on it, I thought.
U: You broke it.
T: Did I? When?

U: They're coming out of back, and one is carrying other one, and other one is telling him where to go.

# eleven.held
T: Is it still raining?
U: Not so much. You can go out.

U: Somebody is shouting at you from that house. He says you stood on his wall, and he says it's third time, and he wants to know who you are.
T: Tell him I'm sorry.

# eleven.closed
T: How many got in?
U: I didn't count, I was with you. When door was open I saw maybe twenty, and then you were on your back and I saw only sky.

# night
T: We had everybody in the one big house, and Nale had them all say their names. It was his idea. It took half the night, and then somebody came in late.

U: Did they say anything, when they came?
T: Not that I heard. Their mouths went a bit.

U: Did they come in?
T: One did. It was stood in the kitchen, and the cook thought it was Nale.

T: Kalak wouldn't have the shutters closed. He wanted to see his one when it came. It came round about twice, I think, and stood there, and then it went off up the road.

U: Where was I then?
T: I didn't know you then. You'd have been up on your mountain.

# night.begin
U: Stand still! When you walk, they walk.
T: I've got to walk sometime.

T: That one's got my coat on.
U: They all have your coat on.

# night.fortress
T: Where've they got to?
U: One is stuck in corner by big stone. He's still walking.

T: Are there any more of them? I keep thinking I've got them all, and then there's one of them doing that thing with his neck.
U: What thing? You do this thing.

# night.held
T: Somebody ought to go round and tell them it's all right, they'll all be sat there with a chair against the door.

U: This one here is still moving.
T: Where?
U: Here, by wall. It's his hand.

# night.closed
T: Who let them in?
U: Some old man. He thought it's you, he said come in, come in, and he had already bread out.

T: What happened over there?
U: They opened door. I said to you, left side, left side.

# ferry
U: Why was it only you?
T: Well, it was just to be for the morning. Jezrien had the whole list of who was where, and I think he got it muddled.

T: There was a sort of a path, about as wide as this, and the river that side, and you couldn't get round.
U: So they come one by one.
T: Three. You could get three.

U: Why didn't they build another boat?
T: What out of? There weren't any trees.
U: Out of houses.
T: Well, I never thought of that.

T: They'd brought all their things with them. There was a table, and he wouldn't have it on. It was still there after, on its side in the mud.

U: How long did you stand there?
T: Since it got light. He'd started the boat by then, he'd done two or three already.

U: Did you sit down at all?
T: I sat on the wall for a bit, after they'd had the second lot.

# ferry.begin
T: Where does it go from?
U: Down there by poles. He says ten people, and no animals.

T: Is that all of them, or are there more coming down?
U: There are more. There's whole road of them.

U: What is that man carrying?
T: That's his door. He won't leave it.
U: They let him on with door?

# ferry.fortress
T: Are they getting on?
U: They're arguing who goes first.
T: Tell them to get on.

T: Has he gone yet?
U: He's coming back. He has to come back first, and then he goes.

# ferry.held
U: You could have got on last one.
T: There were ten on it.

U: They're in middle now. One is waving, I think at you.
T: Which one?

T: Are they over?
U: Most of them. I can't see it from here, you fell on me.

# pass
U: Auntie, is this her name?
T: It's what they called her. I thought it was somebody's aunt they were talking about.

U: Whose was she?
T: She was the Hennas', I think. Or they had the stable and she was the brother's. They weren't speaking.

T: You couldn't hurry her. There was a boy who walked in front with a bit of bread. She'd eat anything, she ate somebody's rope.

U: Why did they go on foot?
T: Well, there was only the one of her. The old people went up on top, and the pots.
U: They could leave pots.
T: You tell them that.

U: Did it snow?
T: Only on top. It was up to here, the last bit, and we had to dig her out, and all they'd brought to do it with was some boards.

U: What was that cloth for?
T: To keep the sun off. There was an old man up there who was sick if he sat in the sun.

U: How did they carry it all?
T: They had one animal, and she had all the pots.

T: They slept underneath her, when it was wet.
U: And she didn't step on them?
T: She didn't step on anybody while I was there.

U: How far was it?
T: It's two days. It took us the best part of a week, because they would keep stopping to eat, and you'd just get the last ones up and the first ones were sat down again.

T: Half of them wanted to go round by the lake. They had it out right there in the yard, and I don't know who decided in the end, I was seeing to the rope.

# pass.begin
T: Is she moving?
U: No. She's looking at something. Now she's moving.

U: Where do they go?
T: Up there, where it goes in between those two. It's not as far as it looks.

T: Mind her feet.
U: You mind her feet! I'm up here.

T: You see that there, with the tent on it?
U: I see her. What is she?
T: I don't know what you'd call it. That's Auntie.

# pass.fortress
T: Tell them they can come on now.
U: They saw it. They're coming.

U: She won't go.
T: Well, give her a minute.
U: I gave her one already.

T: Are they all there?
U: One is missing. No, he's here, he went back for shoe.

# pass.held
U: They're counting. They got to forty, and now they start again.
T: Did they get us?

T: Is that the top?
U: Yes. She sat down.

U: Old one wants to give you pot.
T: What would I do with a pot?

# pass.closed
U: There's nobody with her now.
T: No.

T: Where's she gone?
U: She's up by rocks. She's just standing there.

# lake
U: Where did it go, all this water?
T: Down. There's holes in the bottom. It came back about dinner time.

T: They had a man who sat up on the roof and shouted when it was going. He had a stick in it, and his wife used to shout up to him what's the stick say.

U: Did you eat fish?
T: Every day. Twice, some days.

U: Why do they live in middle of lake?
T: That's where the fish are.
U: They could live next to lake.
T: They said that's what the other lot did.

T: You want to keep your boots off, they only fill up. One of mine went down a hole.

U: How deep was it?
T: Up to your knee. Well, up to mine.

U: What did they do with all that fish?
T: Dried it. It was hanging up all over the place, you had to duck.

T: They put the old boats on top of the houses, for a roof. You'd be lying there in bed looking at where you sit.

U: I don't like water.
T: It's only up to there.
U: There's hole in my pot, at bottom. Every pot has it.

U: Were there big ones?
T: One. It took two of them to carry it, and then they had a row about whose it was.

T: You couldn't sleep there. The water slaps against the posts all night, and you lie there and wait for it to do it again.

U: Did you tell them to leave?
T: Twice. They said not before it had been out again, and there was a man there who said it to me as if I was the one who was going to miss it.

U: Where did they get wood for those houses? I didn't see tree.
T: I never asked. They'd have brought it, I suppose.

U: Did they all go out, every time?
T: Sixteen of them did. The rest cut it up and salted it.

U: Has it got name?
T: It must have. I never heard anybody say it.

T: Can you swim?
U: I'm stone.
T: I was only asking.

U: Who had to go up on roof?
T: They took turns. The boy was the best at it, but he fell off.

# lake.begin
U: You're standing in lake, it's up to where I am. If it comes over I tell you, but then it's already in.

T: Is it going yet?
U: Not yet. That man on roof just sits there, he has stick, he puts stick in, and he looks at it, and he shakes head.

U: It's warm.
T: I said it was warm.

T: See that lump, out there?
U: That rock?
T: It isn't a rock.

U: Who are those, with baskets?
T: They go out for the fish when it's gone down. Keep an eye on them for me.

# lake.fortress
U: There's hole under it!
T: Well, stay away from it.

T: That's another one for it to go down. It'll be gone quicker now, I should think, unless it doesn't work like that.

U: Now everybody is wet.
T: They were wet before.

# lake.held
U: How many baskets is that?
T: Ask her, she's been counting. She had a go at that boy for standing in front of them.

U: They want you to stay and eat, and it's fish, and you say yes because you can't say no to anybody, and then you give it to that dog.

T: Is everybody in?
U: Two are not. I see them, they're coming.

# lake.closed
U: There's nobody in that house, and there's fire on, and there's pot on it.
T: Have you looked in the other one?

T: Are the boats there?
U: Boats are there.

# past.rises
T: It's getting up again.

U: It's up. It doesn't look at you.

# past.down
U: Get up! They all went by you!
T: I'm up, I'm up.

U: Are you up?
T: I'm up.
U: You're not up.

T: Not that leg again.

T: Did you see what that was?
U: No. I was under you.

# past.stone_near
T: How near is it?
U: It's big now! That near!

U: Leave little ones! Big one is nearly there!

U: It doesn't stop! Taln! It doesn't stop!

U: It has long legs! It's nearly there!

# past.stone_there
U: It's there! It's hitting it!
T: I can see it's hitting it.

T: Everybody out of there! Out the back!

U: Leave little ones! Big one! Big one!

# past.well_low
U: You let too many by!
T: I can see that.

T: Everyone back! Leave that, get back there!

# past.at_well
T: Something's got past us.
U: I said this already. Go back.

T: How far back is it?
U: Far. Go under, it's quicker.

U: Back! Back! They're nearly in it!
T: Which side?

# past.storm
U: Why does it go flat, this grass?
T: It goes in, before one of them. Get behind that stone.

U: Sky is black over there, behind you, and those birds that were on roof are not on roof any more.
T: How long have we got?

T: How long have we got?
U: Not long. Go behind big one, there.

T: That's wind. Get in behind something.
U: You carry me! You get in behind something!

U: There's another one coming.
T: Already? I've only just got my boots, all right, all right, where was that rock?

U: Wind is turning. Go, go.
T: I'm going!

# past.storm_over
T: Has it gone over?
U: It's over hill now. There's still water coming down from roofs.

T: Are you wet?
U: Of course I'm wet!

T: Has that taken some of them off the road?
U: Some. There's one on roof, and he's looking how he can get down, and nobody helps him.

# past.copy
U: That one jumped when you jumped.
T: Yes, I saw it.

U: He has same arm as you, that one that you keep near when it's cold, and he keeps it near also.
T: Which arm?

U: It came down where you were standing! There's hole! If you didn't stop to look at your boot you'd be in that hole!

# past.boat
T: There he goes. How many's that? I make it four times he's gone over, or it's five, and he always looks like it's the first one.
U: It's ten in boat. I count only boat.

T: He's pushing off. Did that woman get on, with the baskets? She was right behind the, she'd put one down to do her shoe up.

U: One of them wants to get off again.
T: Well, he can't.

T: He's got them all down one end. Look at that. He's a fisherman, he must know you don't put them all down one end.
U: So shout to him.

# past.behind
U: Big one got up. That one behind us.
T: How far back?
U: Far. But it's walking.

T: What was that?
U: Behind! It's up, it comes after them.

U: It's following them!
T: Yes, I heard it.

# past.runs
T: There she goes.
U: You scared her!

U: She's running! Look, they're all running, and that old man who said he can't walk, he's first!

T: I didn't know she could do that, not with everything she's got on her back. There goes somebody's kettle.

# past.goes
U: It's going! Get away from hole!
T: Which hole?

U: Water goes! Walk other way!
T: I'm trying.

T: Hold on.
U: To what?

U: Man on roof is shouting. I think it's going, it's what he shouts when it's going, and other time he shouts for soup.

# past.out
T: How long does it stay out?
U: Not long. Look how they run.

U: That one put basket down and ran, and now she stands there, and she looks at basket, and she goes back for it.
T: Is she all right?

U: It's all mud here.
T: It's better on that side.

T: There they go.
U: Some have two baskets.

U: They're out, they're all over it. Where do you want to be?
T: Somewhere between them and that lot, only it's mud, and I'll be up to my knees in it by the time I've got there.

T: Did you see where the old one went? She had a stick, and a boy with her, and she was hitting him with it.
U: Behind rock. She found some.

# short.opens
U: Hit it where it's red!

U: Go round to side! It can't turn now!

# short.rises
U: Back to Well! Quick as you can!

# short.stone_near
U: Leave little ones! It's nearly there!

# short.hand_near
U: It's nearly at Well!

# short.stone_there
U: It's there! It's hitting it!

# short.ram_opens
U: This one runs. Don't stand before it.

# short.ram_rises
U: It goes to Well! Get in front!

# short.ram_runs
U: Side! Go to side!

# short.ram_stuck
U: Go behind it, quick!

# short.hand_opens
U: Don't stand on it.

U: Go round it!

# short.hand_rises
U: Run! It's faster than you down there.

# short.hand_runs
U: Move!

U: Out, out, out!

# short.hand_stuck
U: It's shut! Now you can hit it.

# short.well_low
U: Leave that! Leave all of it! Go to Well!

# short.at_well
U: They're going to Well.

U: You're too far from Well.

# short.kit_bearer
U: Don't hit it in front! Go behind it!

# short.kit_duelist
U: He'll jump. When he jumps, move.

# short.kit_student
U: It knows that one now. Do something else.

# short.kit_porter
U: Go under it. It's soft down there.

# short.round_stuck
U: It can't turn!

# bark.opens
T: It's down.
U: Yes! Run!

U: It's on its knees! Go now, what do you wait for?

U: Go for knee! No, other knee.

T: Come on, come on, while it's down.

U: Now, now, now!

T: Is it down?
U: It's down! Go!

U: Go round to side! It can't turn now!

U: Hit it where it's red!

T: How long have we got?
U: Don't talk! Hit it!

U: Did you see how it fell over? First one knee, and then it wanted to put hand down, and there was nothing there! Go, go!

# bark.rises
T: It's getting up again.

U: It's up. It goes to Well, it doesn't look at you.

U: Back to Well! Quick as you can!

U: It was on its knees this whole time, and now look!

U: It has one foot up.

T: That's all we're getting. Mind out, it's coming up.

U: It stands! Come back!
T: One more.
U: No!

T: It's up. Where's it off to?
U: Where do you think? To Well!

U: Taln, it looks at me. It got up, and it looked round, there's you, there's all of them, and it looks at me.

# bark.stone_near
T: It's nearly there.
U: Then go! Go!

U: Hit it now! Not after, now!

T: Somebody get in front of it.
U: Who? There's only you.

U: Leave little ones! It's nearly there!
T: They're on my leg.

T: Legs. Go for the legs.
U: Which one?
T: Any of them!

U: I count its steps. It's not many now.

U: It turns round to Well. It's looking at it!

U: Two more steps and it's in.
T: Ten, more like.

T: It'll have to slow down for the ditch.
U: There's no ditch! You always say ditch, there's no ditch here, it was other place! Hit it!

# bark.hand_near
U: It's nearly at Well!
T: How near?
U: Near! Near!

T: How's it got that far?
U: You let it!

U: It's going in! Taln, it's going in!

# bark.stone_there
U: It's there! It's hitting it!
T: I can see it's hitting it.

T: What's it doing?
U: It breaks Well! Come here and hit it!

U: It's started on Well.
T: I'm nearly, I'm coming, hang on.

U: Leave little ones! Big one! Big one!

U: How much can Well take?
T: I don't know. It took three that time with the, when we had the ladders.
U: So hurry!

# bark.up_on_it
T: Right, I'm on it. Now where's the, hold still.
U: It will not hold still! Hit it!

U: It's warm. Its back is warm.
T: I can't feel anything through these boots.

U: Hold on to something!
T: To what?

T: You can see the Well from up here.
U: Hit it!

T: There's a bit behind the neck that moves when it walks. I'm going to, hang on, I'm going to hit that bit.

U: You're leaning! I hang over edge!
T: You're tied on.

# stone.trod
T: It trod right in the middle of it.
U: I saw. I was on your back.

U: You hit it in same leg whole time.
T: That was the bad one. I'd got it going, it was starting to give a bit every time it put its weight on it.

U: It didn't even stop. It put foot in and stood there.

T: I was round the back of it. I'd come down in the wrong place, and by the time I'd got round it had its foot in there.

U: It's sitting in Well now.
T: Let it sit.

# stone.closed
T: I thought it'd go down. It had that look, it was sort of feeling about for the ground.

U: You should have gone in front. I don't know what you do there, you wave, you shout something. It looks at people when they shout.

T: How long was it up for? It didn't feel like any time at all.
U: You had time. It went past that broken pillar and it stopped there also.

U: One more hit.
T: You don't know that.
U: One! I felt it in stone.

U: I shouted. Did you hear me?
T: I heard you. I was up in the air.

T: What did it want to come this way for? There's all that room over there.

T: Next time we leave the little ones alone and get on it sooner.
U: You said this last time.
T: Did I?

# bark.ram_opens
T: That one's not kneeling like the other one did.
U: Don't stand before it!

U: This one runs. Don't stand before it.

T: What is it, a cow?
U: You go ask.

U: Don't stand where it looks!

U: It's running one again. Stay at side of it.

# bark.ram_rises
T: It's off down the road again.

U: It goes to Well! Get in front!
T: I'm not getting in front of that.
U: Then behind! Go!

T: Which road's it on?
U: That one. Go, go!

U: It stops looking at you. It goes for Well now.

T: Is it leaving?
U: To Well, it leaves. Run!

# bark.ram_runs
U: It scrapes with foot. Move!

T: Here it comes.

U: Side! Go to side!

T: Is it me it's after?
U: Who else is here?

U: It comes, it comes!

U: Left! No, your left!

T: Who's it looking at?
U: You! It looks at you!

# bark.ram_stuck
U: It's stuck!

T: It's got its head in the ground.

U: Look, it can't get out. Go!

U: Go behind it, quick!

U: All eyes are open! All of them!

T: How long's it going to stay like that?
U: You ask me now?

U: Ha! Pull, pull! You have to go backwards, you don't know how, you never went backwards!
T: Are you talking to that thing?

T: Is it stuck?
U: Stuck, yes!

# bark.ram_met
U: It doesn't look where it goes, it puts head down and then it's all legs, and it only finds out what it was after.

T: Did you feel that?
U: I'm in pot. I hit my head on lid.

U: Put another one there! Same place!

# bark.hand_opens
T: What's that? That wasn't there before.
U: Don't stand on it!

T: There's more of it under the ground.
U: Is it under us?

U: Go round it!
T: Which way round?
U: Any way!

U: Nine. I counted twice.

U: Don't stand on it.

# bark.hand_rises
T: It's gone back under. Where's it headed?
U: To Well! Under road!

T: That's not towards us.
U: No. Well!

T: Did it go past us?
U: Yes, yes. Go back!

U: It goes for Well now. I feel it in pot.

U: Run! It's faster than you down there.

# bark.hand_runs
T: The ground's moving.
U: Then you move!

U: Move!
T: Where to?
U: Not there!

U: It's under us!

U: Stones in ground, all round you! Go!

U: Here it comes, here, here!

U: Out, out, out!

# bark.hand_stuck
T: How do I get in there?
U: Why do you want in?

T: Is that all of them shut?
U: All nine.

U: Hit that one!
T: Which?
U: That one, near you!

U: It's shut! Now you can hit it.

T: What's it got hold of?
U: Nothing! Go!

U: It caught only dirt. Ha!

U: Eyes are open! On knuckles, there!

# bark.hand_met
T: Can it let go of that rock?
U: I don't know. It has it with whole hand, thumb also. Go, before it looks what it has.

U: That was loud. My lid came off.
T: I've got it, I've got it, I'm standing on it.

U: What was that?
T: It hit something.
U: What did it hit?
T: Does it matter?

# bark.hand_open
U: Do they always open like that?
T: I wouldn't know. I was coming up for some air, and it was in the way.

U: Next time you say something before! I had my, I was just, I had everything lying nicely in here!

U: You didn't say we go in there!

T: Is it dead?
U: No! It's only open. Hit it!

# bark.down
U: You were gone long time. I talked to them. I said he's coming back, and they didn't listen, they all went over there.

T: Who hit me?
U: Big one, on your left. I said left. I said it, and you looked left, and you said where, and then he did it.

U: Get up! They are at Well!

T: Not that arm again.

T: Did I drop you?
U: You fell on me, it's better. When you drop me I roll, and then they all look who's rolling.

# bark.well_low
U: Well is going out!

U: Leave that! Leave all of it! Go to Well!

U: Look at Well! Taln! Look at it!

U: There's only little bit left in it!

U: It's nearly out!

T: How bad is it?
U: Bad!

T: Who's on the Well?
U: Everybody!

# bark.at_well
U: They're going to Well.
T: How many?
U: Enough! Go back!

U: Who is at Well?
T: Nobody.
U: Yes, nobody! Go back!

T: Something's got past us.
U: I said this already. Go back.

U: You're too far from Well.
T: I know I am. I'll just do these, there's only these four, and then I'm, there's five.

T: How far back is it?
U: Far. Go under, it's quicker.

U: Back! Back! They're nearly in it!
T: Which side?

# bark.quiet
U: Hey! You with no neck! By that stone!

U: Porridge is back. Big one, on left.

U: Nobody could climb me. They came with rope, they came with ladder, one came with his whole family and they had to sleep on ledge.

T: What's that noise? It's like somebody pulling a boat over gravel, and it goes up at the end.
U: That's me. I'm singing.

T: Sit down a minute, if you want.
U: I'm sitting.

T: Is it over?
U: They stand in road and talk. I think that one with arm is telling others whose fault it was.

T: I'm going to see to this strap, because it's been cutting into me since that wall, and if I leave it I'll only have to do it when they're on top of me.

U: You have something in your hair. It's black.

U: How many was that? You must know roughly. Was it more than before, or was it like before, or, you don't have to say number.

T: I had a bit of string. I had it when we came in here, I know I did, because I thought, that'll do for the lid.

U: One is lying there and he looks at you.
T: He's all right. He can't get up.

T: That's my back gone. It's not when you land, it's when you go to get up and you've got one foot on something.

U: It smells like when they left all those fish in cellar, and nobody said, and then it was summer.

T: Can you go round a bit? You're digging into me just there, there's a corner on you.
U: I'm in pot! Pot is round!

U: Do you know this song? I sing it now in my head, it goes up, and then it stays there very long, and then stone falls down.

T: I can't get this open. It's got something down the side, and I had the thing for it, the little hook, and I think I threw it at somebody.

U: Is that yours?
T: I don't think so. What is it?

U: Is it broken?
T: That was broken before. That was broken when I got it, the man said it only wanted a new pin, and it's never had one.

U: Who said this?
T: You did.
U: When?

T: From here?
U: From there. Here you can't see anything.

T: Which arm?
U: Other one. It hangs.

U: They carry it to big stone, and then they stand, and then they carry it back. Third time now.

T: How far?
U: To big stone and back.

T: I thought you said something.
U: No. I said something before, when you were running, and you said what, and I said it's nothing.

U: He still walks round and round, that one. He was going to come over here, I saw it, he even started, and then he went back.

U: You want me to count?
T: No.
U: I counted already.

U: Did he look?
T: No.
U: I think he looked.

T: The small one was first. No, hang on, that was yesterday. Was that yesterday? The one with the bad leg.

T: Like this?
U: More up.
T: That's as far as it goes.

T: Is it wet?
U: No.
T: It feels wet.

U: What did you put in my pot? It's small and it's hard, and when you run it goes tock.
T: I don't know, that was in my pocket, and the pocket's gone.

T: Since when?
U: Since you jumped. It's been loose since you jumped.

T: Me?
U: Who else? You sing it every time you go up. It's always same bit.

T: Did we have breakfast?
U: You ask me this every day!
T: Well, every day I think we might have.

T: Is that grinding them, or is that you?
U: Some of it is me.

T: I thought I heard my name.
U: I said it. I wanted to see if you're awake, because you stood there with mouth open and you didn't do anything.

T: Left a bit.
U: You talk to me?
T: No.

U: There is something on your shoulder. No. Other one. It was there before also, but it was smaller, and I thought it is part of you.

T: Do you ever get so you can't tell if you're hungry or if you've just been hit?

T: You can tell a lot from how they stand. That one's been standing there since we got here, and he hasn't shifted his weight once, so he's either very good or he's stuck.
U: He's stone.
T: Oh, he is.

T: When I was at the, um. With the tall fellow. You weren't there. Never mind.

U: How is knee, that one you don't talk about?
T: It's all right if I don't bend it. And then of course you have to bend it.

T: I knew a man who could whistle with a mouthful of water. That's all he did. And we still put him on the list every time, because nobody wanted to be the one to tell him.

U: Go slower! I am full to here, and every time you step it goes up, and it goes in place where I talk, and then I, blub, you see? You see?
T: Sorry.

T: If I put you down here for a second and went and had a look round that corner, would you be all right? I wouldn't be long.

U: He comes, he looks at Well, he goes again. He comes, he looks. I think he forgot what he was sent for.

T: It's all down my side. It's either yours or it's mine.
U: Smell it.

T: I had a good one, a really good one, it fitted your hand, and I threw it at somebody, and that's the last I saw of it.

U: I say it now, before I forget. When you turn left you always turn too much, and then you turn back. Every time. That's all.

T: There's a bit where it doesn't hurt, if I lean like this, only then I can't see anything.

U: I was thinking about spoon. You had spoon, wooden one, and then you didn't have it, and nobody said one word about it.

T: They all do that, have you seen, they get to about there and then they slow down, and they sort of bunch up. I think it must be soft just there.

T: I'm not asleep. I'm just doing one eye and then the other one.

# bark.kit_bearer
U: You won't get through that stone he has in front. Go round him.

U: Don't hit it in front! Go behind it!

# bark.kit_lamp
T: Not yet, not yet. Let it get in with the others first.

U: That one goes off when you hit it, so hit it over there, not here.

# bark.kit_duelist
T: This one's for me, then.
U: Look at his feet.

U: He'll jump. When he jumps, move.

# bark.kit_student
U: It knows that one now. Do something else.
T: Like what?
U: Anything! You have four!

T: He's worked it out. All right, I'll change.

# bark.kit_porter
U: Go under it. It's soft down there.

T: I can't do anything to it from up here.
U: So go down.

# bark.pillar
U: What was that?
T: The pillar. It's all right, it's down.

T: Look at that, it's come down the whole length of them.

T: Did it get them?
U: It got ones who looked up. Rest went round other side and now they come here.

U: Do next one! Next one!
T: I've got to get up first.

U: That was standing there very long time. Somebody's bird was in it.

T: I only leaned on it. All right, I leaned on it quite hard.

# bark.perch
T: Keep still, will you? I'm on about that much rock here and half of it's loose.
U: I don't move. It's you.

U: I don't like up here. When I was hill I was much higher than this, but then I was also underneath.

T: They can't get up here, can they? There's one with his foot on it.
U: He has his foot on it whole time. He doesn't know what comes after foot.

U: They're going by!
T: I see them.
U: So shoot!

T: How do I get down? I can see where I came up, and I'm not doing that backwards.

U: So now we're up here, and they're down there, and they go where they want to go, and you stand here and you breathe.

# bark.nine
U: It dropped one on them!
T: Good. That side again, then.

T: How many has it got left?
U: I can't see back of it. From here it's three, and there's one that shakes, I don't know if you count that.

U: Don't stand there!
T: Where?
U: There! Where you stand!

U: One stone came down and there were five of them under it, and then there was only stone. I like this Fortress.

# bark.round_meets
T: Do they ever stop?
U: I watch whole time, and I thought one time that they stopped, and it was you, you were running same way.

T: How do you get in there?
U: Wait until big one is past. Not now. Not now. Now!

T: Can we leave that one?
U: No! It sits on road!

U: Don't stand there! Stone comes round!

# bark.round_inside
U: Now they go round us!
T: I know. Keep down.

T: All right, we're in. I hadn't really thought about the next bit.

U: I don't like it here.

T: Shout when they come in. Not before, or I'll only jump and there's nowhere to jump to.

U: Behind you! No. It went by.

# bark.round_stuck
T: What's it caught on?
U: Who cares? Hit it!

T: It's stopped.
U: It still pushes! Go, go!

T: How long have we got?
U: Until that breaks.

U: It can't turn!

# bark.hurt
U: Go under. You're leaking.
T: In a minute.
U: Now!

T: I'll have to sit down in a minute. I can't see out of this eye.

U: Leave them. Taln. Leave them!

T: I'm all right.
U: You went sideways since that wall. That's why we are over here.

# bark.giant
T: Go on, then. Go on!
U: It doesn't hear you.
T: It's going, look.

U: This one is too big. He can't get through between those two, look, now he's stuck with his shoulder, and he pushes, and it's him who made them wait.

U: Does it know who we are?
T: I should think so. It looked at me when it got up.

U: That is bigger than you!
T: It's meant to be.

T: You've got to say it to them twice, that's what I've found. The first time they just look at you.

# round
T: Why've they stopped?
U: They wait for one in front to go first. Nobody likes to be one in front.

U: Nine behind you. Ten, that thin one came round.
T: I know they're behind me.

T: They used to just walk into me. One after the other, you could count them off.

U: In winter wolves sat round hill like this, four days, and then it snowed and they left, all but one.

T: Come on, then. One of you.

# jumped
T: That one came over the top of the others. I didn't see it till it landed.
U: I saw. I was about to say.

U: They bend knees first. Look at knees.
T: There's thirty of them, I can't look at everybody's knees.

T: Ow. That's the bad shoulder, too.

U: Why do you stand there when it jumps?
T: I had my back to it.

# turned
U: Some went off road. They come here.
T: For me?
U: I am in pot. For you, yes.

T: The small ones have turned round, look. By the second stone.
U: Let them, then they are not at Well.

U: Five dogs, on right.
T: I've got them.

T: I'd sooner they came at me than went past, if I'm honest.

U: They know which one is you now. Before, they ran past you to Well, hundred of them, nobody looked.

# thief.took
U: {name} has it! That one, with your plate, I call him {name}!
T: Don't call it that.

U: He pulled and I felt it in handle. {name} has your plate, he goes back now, behind others.

T: He's had that off me. I was looking at the other one.
U: That was {name}.

U: Hey! That is his! {name} has it, he is putting it on.
T: Where's he gone?

T: That was on properly, that was, I did that one up myself this morning, and I went round twice because of the wet.

U: Your plate goes that way. {name} has it, and there are some small ones in front of him.

T: Has he got the strap as well?
U: {name}? I can't see from here. You have to turn.

U: You go wrong way! Other way, by stone! {name} has it, not that one!

T: Oi.
U: It is {name}. He has it on already.

# thief.back
U: {name} came back, and he still has it on.
T: Has he. Where?

T: That's my plate. That's the one from before, with the dent by the buckle. Has he had it on the whole time?
U: {name}? I don't know, I don't see him in between.

U: {name} is with this lot. Third from left, or he was, they moved.

T: He's done the buckles up wrong. It's upside down on him, that's the bit that goes under your arm.

U: {name} is here. He is behind those two. I think he is behind them, or there is one more like him.

T: Is that {name}?
U: I think it is {name}. He has something on.

U: That is {name}, he took it before. By rock. No, your other side.

# thief.down
T: There. Give it here.

T: It stinks of him.

U: {name} is down. Take plate, take it, before you go off again.

T: That's a new dent, that's not mine, and he's had the strap through the wrong side.

T: Right, so that goes on top, and that one goes round there.
U: Behind you there is one.
T: I've seen him.

U: You have two on now.
T: Two what?
U: Plates.

# thief.away
U: {name} went off over rocks with your plate.
T: I saw.

T: I'll have another one on when I wake up, it's not that. They never sit right, though, not for the first few days, it's always a bit up here.

U: He jumped over that big stone with plate on. I don't know if you can jump over that.

T: Did you see which way he went?
U: {name}? Up. Then I don't know, I am in pot.

T: Wasn't he here just now? I thought he was over by that fallen one.
U: {name}? He was, yes.

T: I don't like him having it.

# before_him
U: That one with big shield has gone round to your right and you didn't tell him.
T: I never tell them. They just go.

T: What's he looking at? There's nothing... oh.

T: I can't see a thing past him. No, leave him, it's all right.

U: Shield one stands in front of you now. He did not ask.

T: There was a man at home who'd walk on the outside of the road when there were carts. My mother thought he was after something.

# mended
U: One with lamp has somebody. That one that had no side.
T: He's had that a while. Since the stones, I think.

T: There's one of mine gone and sat down.
U: He goes to lamp. He is broken.
T: I know he's broken, I'm only saying he's sat down.

U: He is up again. Same one.

T: I don't know what it is they get off that lamp. I stood by it a whole evening once and all I got was a headache.

U: Two by lamp now. Dog is one.

# grew
U: Lot of them.
T: There's more than last time, isn't there? I thought it was me.
U: I said so. Lot of them.

T: I was hoping they'd be a bit tired.
U: These are other ones. Ones from last time are all over side of hill and some are under that stone, you put them there.
T: No, I know.

T: Is that more than it was?
U: More than when? At place with ditch it was more than this.
T: Which one had a ditch?

U: Not many got to Well last time. Now look.
T: Yes. I see them.

T: Look at that. That's half as many again, that is. And I'd told myself it'd be quiet, after last time.

U: I see end of it. No. That is only bend, they go on behind.

T: Does that look like a lot to you?
U: You said that at bridge too, and it was forty, maybe not even. You were just tired.

# bark.crowd
U: Again! Do it again!
T: Hang on, I've got one stuck on my foot.

T: Did I get them? I had my eyes shut for the last bit.

U: You landed on all of them! That one at back was running, he almost got there, he had such face!

U: You could tell me first!
T: I did. I said hang on.

T: What did I land on?
U: Big one, and little ones were under him already, I think they were hiding from you.

T: I felt that in my teeth. I came down and there was one lot of them, and then there was sort of nobody, just a lot of feet.

# knack.twice
T: Did I miss it? I felt it hit something, and it's still stood there, look, it hasn't even got a mark on it.
U: No, you hit it.

U: Don't lean on that.
T: I'm not going to lean on it. I'm going to jump on it.

# knack.ahead
U: Who was that at back? He was there with big thing on his head, and then you went through, and now I see only thing.

T: Did I hit all of those?
U: You didn't touch them.

T: I can't stop any shorter than that. It's the ground, there's nothing on it to stop with.

# knack.clouds
U: Wait till that's gone.
T: How long?
U: I don't know. Count ten.

T: They walk right into it. You'd think the second one would have a look at the first one.

# knack.gaze
U: In eye!
T: I know it was the eye.

T: What's wrong with the others? I only did the one.
U: They stood next to him.

U: That one on left isn't sick.

# knack.returns
U: It's coming back.
T: What is?
U: Wall!

T: Where did I put that wall? I had it going up the hill, and then I looked round for something.
U: It's behind you! It comes back! Move!

# knack.rubble
T: There goes the left end. That's all right, that's what it's for, it can take some of them with it.

T: That was a good stone.

# knack.last
T: Who was that?
U: One with bad shield.

U: Another one down, that one who always stands at end. He got two of them before.

# knack.sick
U: Wash your hands.
T: With what?

T: That lot look green. Do they look green to you? It might only be the light off that crack.

T: Has he been touching me?
U: Who?
T: The one with the sling. Look what he's throwing.

# bet.first
U: Give me stone.
T: What for?
U: For in here. If you can't do what I say, I get stone.
T: And if I can do it?
U: I don't know. I shout at them for you. Loud.
T: All right.

# bet.crowd
U: You won't get {n} in one go.
T: I've had {best}.
U: I said {n}.

U: {n}. One landing.
T: Where am I supposed to find {n} standing together?

T: How many was that, {last}?
U: Some rolled. I don't count ones that roll.
T: They all roll.
U: Then get {n} that don't. Stone says you can't.

T: What if I get one short, does that count? If there's one that's nearly under it, his leg or something?

# bet.fast
U: Could you come down harder than that? I'll bet you stone you can't.

U: You're slow. I started song when it got up, and I'm at end of song, and I did all of it, also that part you don't like.

T: That one hurt my knees.
U: And it wasn't even fast. I bet you stone you don't get any faster.

U: I had goat that fell off me once, and he was quicker than you, and he wasn't even trying. I bet you stone.

# bet.air
T: What are you counting?
U: How long you're up. That was {last}. It's not good, {last}, I didn't even get my lid down. Do {n}.

U: Birds, how long do they stay up? Some of them never come down, somebody told me this, they sleep up there. I'll give you {n} seconds.

U: Can you stay up there longer? It's better air, and I can see where they're all going. {n} seconds, I say you can't.

U: You go up and I think, now we have some peace, and then we're down again. {n} seconds. I bet you can't.
T: I'll see what I can do.

# bet.sick
U: {n} of them in one go. With that sick stuff.
T: You hate the sick stuff.
U: It gets in pot. So do it once, properly, and put it away.

U: Was that {last}?
T: I didn't count.
U: I think {last}. I bet you can't do {n}, though. With sick ones, when they go off.

U: How many went off, all together, that last time?
T: {last}, I think. It was hard to tell, some of them were only lying down.
U: Then I say {n}. {n} you can't.

T: They won't stand together when they've got it. They wander off. I've had {best}, and that was with a wall behind them.
U: I said {n}.

# bet.crush
U: How many fit under that wall?
T: Depends how they stand. If they're all pushing you'd get, I don't know. The fat ones don't go under at all.
U: I say less than {n}.

U: Shouldn't you push it from other side?
T: From what other side?
U: So it goes where they are. {n} of them, I mean, in one go. You never get {n}.

U: Last time you pushed it, it went past them like cart, and they stood there and looked after it. So. {n}.

# bet.giant
U: Your stone boys never stand still. I say you don't get big one up.
T: They will.

U: Can they still do big one? All of them in one?
T: If they're close enough together, yes.
U: I haven't seen it in long time. I don't think they can.

# bet.elite
U: There's another big one coming.
T: I see him.
U: {n} seconds. If he is still up then, I want stone.

T: What was wrong with how I did the last one? It was {last} seconds.
U: You went round it, and round it, and you hit it on that part that's all stone. {n}, next time.

U: How long did that one take you, that big one?
T: {last} seconds.
U: Next one, {n} seconds. I'm sitting here with nothing to do, you know.

# bet.clean
U: Something hit pot again.
T: Sorry.
U: Can you do {n} seconds without?
T: Probably.

U: {n} seconds in there, and nothing hits you. You can't do that.

U: They hit you and I hit wall in here, every time. {n} seconds, and nobody hits you, or I get stone.

# bet.done
T: Well?
U: I saw, I saw.

U: That was luck. One was down already, and that one at side, he only fell over because other one fell on him.

T: That was {hits}.
U: One was down already.
T: Toa'uma.
U: All right, all right.

T: There.
U: I saw.

U: I wasn't looking. I was going to look, and then there was dust. Did you do it?

T: Go on, then.
U: Not yet, they're too far.

U: You did it. All right. I'll shout.

U: You were lucky there.
T: You said you'd shout.
U: When they're closer.

U: Fine. Fine. Wait till there's more of them.

U: That last one I give you because I'm nice. He was standing next to it.

# bet.shout
U: HEY.

U: GO HOME.

U: BACK. GET BACK, UGLY.

U: Hold pot still. YOU LOT. OUT.

U: OFF HIM. ALL OF YOU. OFF.

U: Duck. HEY.

U: HEY. HEY. GO AWAY.

U: Ears. MOVE.

U: NOBODY ASKED YOU. OUT.

# bet.not
U: That's stone you owe me.
T: All right. Not now.

U: Time. That's stone for me.

U: I get stone. That one, by your foot. No, other foot.

T: Does it have to be one from here? They're all sharp.
U: Yes. Put it in.

U: Time's gone. You owe me stone.
T: Which one do you want?
U: That one, by wall.

T: How many have you got in there now?
U: {pot}.
T: It feels like more.

U: You forgot about bet.
T: I was busy. I had one of them on my arm and one of them doing something behind me.
U: I wasn't busy. Stone.

U: Put it on top. Last one's poking me.

T: Do I have to bend down for it now? If I go down there I'm not sure I'm coming up again.

T: I nearly had it. I had it, and then that one got up again.
U: He was never down. Stone.

# was.down
T: What did I miss, when I was down?
U: Some went in, small ones. And one stood over you, I think he wanted your belt.

U: You keep falling down. What is wrong with you?

U: You were lying there and I said get up, and then I said it louder, and then I sang bit, and then one of them stood on pot.

# was.duelist
U: That jumping one goes for you and nobody else. When his ring comes, walk out of it.
T: I know what to do. I was tired.

T: I let that jumper get in behind me again.
U: He's stuck for while after he lands. Hit him then.

T: He does this thing with his shoulder before he jumps. I saw it about the fourth time, and I was so pleased with myself I forgot to move.

# was.brute
U: That big one with fists. He swings, you walk into it. He swings other way, you walk into it.
T: I was trying to get past him.

T: Did you see how far I went when the big one hit me?
U: I went also.

T: I got in under his arm, which was the idea, and then he just sort of sat on me.

# was.slinger
T: I've still got grit in my teeth from those stones.

U: They throw stones when you stop. Don't stop.
T: I have to stop sometimes, to get my breath.

U: I counted eleven stones, and two were for pot, so nine for you.

# was.they
U: You had your back to them.
T: They were all round me. I had my back to somebody whatever I did.

T: You get one off your leg and there's one on your arm, and by the time you've done the arm it's the leg again.

# was.clean
U: Nobody touched you! I looked whole time.
T: That one at the side nearly did.

T: I'm not even tired.
U: Good. Carry me on other side for bit. This side is worn.

U: Not one! Not even small one! I was going to say it when we were in there, but then I thought, no, I say it and it goes wrong.

# was.close
U: I don't want to do it like that again.
T: No. Nor me.

T: That was close, wasn't it?
U: Too close. I said they were in there. I said it twice.

T: How much was left in the Well, at the end?
U: Bit at bottom. You could see stones through it.

T: I could see it going down, and I was right over by the big rocks, and I just thought, well, run, then.

# was.whole
T: I might have a wash in that, while it's full. I don't mean all of me. Just my feet.

U: Look at Well. It's full up to edge.
T: Don't lean out.

T: I kept looking round to see how it was doing, and it was always the same, and after a bit I thought I must be looking at it wrong.

# was.one_side
T: They didn't get near it today. I had one get as far as that flat stone, and he looked at it, and I came down on him.

U: All of them on one side, whole time, like somebody told them. On other side I could have had sleep.

# was.crowd
U: That was {n} at one time. What did you do?
T: I just came down on them.
U: Do that again.

T: I was going for the two at the front. The rest of them just happened to be standing there.

# was.meteor
U: I don't like it when you go up so high, and you don't say when. You could say now.

T: I came down on my bad ankle, the left one. I had it all worked out, and then there was somebody there.

U: When you go up I look out of hole and I see your foot, and then I see all of it, whole place, very small, and then I don't look.
T: I look at where I'm going to land.

# was.plague
T: My hands are all sticky with that stuff. I touched my face before I thought, and now I can't feel this side of it.

U: You have some of that on your neck. Other side. Lower. Now it's on your hand.

U: Some of them were walking about sick whole time, and you didn't do anything.
T: You leave those. They give it to the others.

T: It's got in my sleeve, it's got in my other sleeve, and now I've touched my face.

# was.earth
U: You made so many walls, I couldn't see anything.

T: I've got stone dust in my eyes, and I went to wipe them, and I've got it all on my hands as well, so that's worse.

T: That last wall came up crooked.
U: Ground's crooked there. Put it further back.

U: You make so many walls now, and you still stand in front of them and not behind.
T: I like to see what's coming.

# was.summon
U: Are they always so quiet, those men of yours? I said to one, good that you're here, and he didn't say anything.

U: Your men stand in my way. I can't see what's coming.
T: I'll put them over on the left.

T: One of my men had a hat on. Did you see?
U: No.
T: It might have been his head.

T: I said thanks to one of them. I know they don't hear it, but he'd come all that way with his arm off.

# was.near
U: We should go to big one sooner. It walks slow at start.
T: I wanted the small ones out of the way first.

U: You could hear big one walking. Why didn't you go?
T: I was busy here.

U: It was from here to that stone. Not that stone, that one, small one. That's how near it was.
T: I know, I was under it.

# was.stones
U: If you come at them from side, you slide off, and it doesn't hurt.
T: I'm usually going too fast to pick.

T: It looked flat from up there. It's got a sort of lip on it, and that's what I came down on, with this hip.

# was.under
T: I've got something in my ear from down there. It's moving about. If I put my head on one side it goes round the other way.

T: I hit my head on one of those roots. You'd think I'd see them, they're as thick as my leg.

T: You forget how cold it is down there, and then you come up and you've got to hit something, and you can't feel your hands.

# was.on_it
T: My legs are still going. I'm sat here and it feels like I'm up on that thing.
U: You're not. You're on ground.

U: When you stand on big one I'm on wrong side of you. I see sky, and then I see ground, and I don't see what's coming.
T: I need that hand.

T: The first couple of times I just stood there. I didn't know what to do once I was up.

U: It went right into small ones. Did you do that?
T: I was looking over there. I think it goes where I look.

U: It threw you higher fourth time.
T: Did it?
U: Maybe third.

T: I've got one boot that grips and one that doesn't.

# was.long
T: I need to sit down for a bit. It's all this going up. The coming down's all right.

U: Are you walking like that because of foot?
T: I'm walking like this because it's late.

U: What was first thing we did here?
T: The small ones, over by the wall.
U: No. That was other day.

T: My eyes hurt. If I shut them I'll go off, and you'll shout, and I'll hit somebody.

U: When we started I was thinking about something, and I thought it all way to end, and then from start again, and you were still at it.

# was.quick
U: Already? I was going to sleep for this one, I had it all ready, I pulled lid down and everything.

T: Well, that was easy. I'd only just got warm.
U: Don't say that.

U: You're sure that was all of them?
T: I think so. I'll have a look round.

T: I'd got myself all ready for that, strap and everything, and then it was over. I don't know what to do with myself now.

# was.total
T: How many's that now, do you know?
U: {n}, about. I missed some at start.

U: That's {n}. I counted some of them twice, maybe, you were jumping.

U: Do you know how many you've broken now? {n}.

U: {n}. I do five, then stone, then five, then stone, and then you fall on your side and my stones go everywhere. So {n}, more or less.

# was.again
U: Do you want to leave this one and do other one first?
T: No. I'd only think about it.

U: It was same as last time. They came in where you weren't.
T: I was on the other side.
U: Yes.

T: If I go round by the left this time, and leave the big one alone till I've done the others, I think that's it. I thought that yesterday as well, though.

# was.both
U: That jumping one came, and that one with carrying pole, both at once.
T: I know. I was in the middle of it.

U: When two of them come, take jumping one first. Other one only carries.

T: You can't look at two of them. I tried it, I looked at one and then I looked at the other one, and then I was on my back.

# was.fort
U: Look up sometimes. They threw at you from up there whole time.

U: You hit it and it dropped piece on you, and you hit it and it dropped piece on you, and I said, Taln, stand somewhere else.
T: It's the only place you can reach it from.

# was.elites
U: Who sends those big ones?
T: I don't know. I used to think they all came from the one place, but they don't look it, do they, when you see two of them together.

T: They never say anything. You'd think one of those big ones would, they've got the face for it.

# bet.pot
T: What do you want all those stones for?
U: I want them.

T: The strap's cutting into me.
U: It's seven stones.
T: Can some of them go?
U: Which ones? That's from gates. That's from dark place. No.

U: When I shout now, does it go further? I put stones round like this, so it all goes out at top.
T: Bit further, yes. It goes right through my head.

U: There was slope, on this side. Sheep went up it.
T: Did you mind?
U: One I minded. Every morning, same one, same place.

# roots.fort
U: It goes all way down, that. I looked for end of it, and I got, I don't feel well. Don't tip pot.

U: I had roots. Not like that, they were thin and they had water in them, and there was something living there that went tick, tick.

# roots.falls
T: One of them's come off. That'll be from when I hit it up there, I thought I heard something go.

# roots.well
U: That's Well, there, with strings on. You were going other way! You went whole time towards that one, and that one's theirs!

# roots.five
U: How many has it got left?
T: Four. No, there's one round the back, and it's thicker than the others, I don't know if I'd want to be under that. Five.

# left.wall
T: I put that too far over last time. If I'd had it about there, no, more this way, they'd have had to go right round it.
U: I said this. Last time I said it.

U: Somebody was at your wall. All good stones are gone, those flat ones, and they left you ones that roll.

U: You leave your walls everywhere.
T: Where am I supposed to leave them?

U: This is that wall you made when you had stone in your boot, and you said you'd take it out after, and we went home with it.
T: It's still in there, I think.

T: They've been all round it. Look at the ground. They must've stood here and had a look at it, the whole lot of them, and then gone round.

# left.wall_far
T: Somebody's built a wall here.
U: That's you, that's yours, you built it and you said that'll do, and I said it won't, and you kicked it and it was all right.

T: Whose is this? They've got the bottom course right, and then you can see where they stopped caring.
U: Yours!

U: There is your wall, in front of you.

T: Is this all right to stand behind?
U: You built it, I don't know. I only know you had bad hand that day and you did most of it with foot.

U: Your wall is falling down. Short one, there.

T: I don't remember it being this short. I had to stand on my toes, didn't I, or was that the one with the steps?
U: You were on your knees. Then it looks tall.

# left.cairn
T: There's my heap, look.

U: One stone came off top of your heap. It didn't fall, I think somebody took it, it's not here anywhere.

T: I could use that. If I came off that rock there and got my feet about in the middle of it.

U: Your stones are here still. I thought they take them.
T: What would they want with them?

U: I counted them when you made it, and there's one too many now, and I don't like that.

# left.cairn_far
T: Is there somebody under that?
U: No. You put it there to jump on. You were very pleased, you walked round it, and then you didn't jump on it.

T: Are we allowed on that?
U: It's yours! Go on.

T: You see a heap like that and you think, well, somebody took a lot of trouble over that, and then you think, who's got the time?
U: You had time. It was before lunch.

# left.soldier
T: How long have they been like that?

T: Were they facing that way before?
U: I don't know.

T: I thought there were more of them.
U: There were more.

U: I think one of them is asleep. He has mouth like when somebody sleeps, and that other one holds him with shoulder.

T: Up you get, come on.
U: You have to go nearer.

T: I told them stay there, and they've stayed there, and now I feel bad about it.

# left.soldier_far
T: There's some people over there on their knees.
U: They're your soldiers.
T: What are they doing down there?

T: There's men sitting over there.
U: They are yours. They sit where you left them, and you come back, and every time you say, who are those men.

T: Don't go too near. They could be anybody's.

T: Do we know those people? That one's got a look of, he's got his spear in the wrong hand, I'd have said something.

U: I shout at them all time we come down this road, hello, hello, and not one looks, and I thought they're angry, and then I see it's yours.
T: They don't look round for me either.

# left.bush
U: It's same place where you were lying.
T: I don't want to hear about it.

U: What did you do, plant it?
T: I didn't do anything, I was on my back. I suppose some of it came out of my pocket.

T: That bush has got bigger. It was up to here.
U: It wasn't there at all before.

U: Come away from that.
T: I'm nowhere near it.

U: You bled on it and it came up, so don't sit on anything else here, I don't want whole garden.
T: I wasn't sitting. I'd been knocked over.

# left.bush_far
T: What's that growing there? I didn't think you could get anything to grow here, I tried some beans once, I put them in my, well, it doesn't matter.

T: Can you eat those?
U: No!
T: I was only asking.

T: Something's come up over there by the road, a green thing. I wouldn't have said you could get anything to grow here. You'd want to dig it over first.

# left.heap
U: That's its head!
T: Don't shout. Is it moving?
U: No. It's only head.

T: Nobody's cleared that up. You'd think they'd want the stone.

T: I thought it was bigger, this one, when it was coming at me.

T: Can we get over the top of that?
U: Not with me on your back.

U: You said they come for this one, you stood there and said somebody will come and get it, and I waited, I looked every time.

T: Is that the one from before?
U: Some of it.

T: I keep thinking I'll go past it and it'll get hold of my foot.
U: It was other one that gets feet.

U: There's its elbow, there's its other elbow, and that's that piece that came down next to me, and I said, Taln, that was near, and you said what was.

# left.heap_hand
T: Is that a finger?
U: One of them.

U: That is thumb.
T: You can't tell that from here.
U: It's thumb.

# left.heaps
T: They just leave them lying about.
U: You leave them lying about!

T: You can't get through here any more.

U: There's more of them than last time. That one I don't know. That one I know, and that one is from when you had no shoe.

U: You put one here and one there and one by bend, and now it's like walking through somebody's kitchen.

# left.heap_far
T: Where did they get all this stone from?
U: That was walking around, all that. You hit it.

T: What did that?
U: You did.

T: Somebody had a job with that one.
U: You. Three days you said your back hurts from it, and you lay on ground and said don't talk to me.

T: Was there always a rock there? I came round here in the dark once and I walked right into something, and I never found out what.

# wear.1
T: Was that mine? Oh, it was. That's the one with the bad buckle.

U: Something came off you. On my side.
T: That's the shoulder. It's all right, there's still one bit on.

T: My leg's cold.

U: You are louder on one side now. Before it was both sides and I could sleep with it.

T: I'm not going back for that. It's been under about six of them already.

# wear.2
T: Most of that was my own work, that chest piece. It was off a man who'd been shorter than me, and I hammered it out over a post, two evenings, and it still cut me here.

U: There is one still on, on your leg. I hear it when you walk, it goes tock, and then nothing, and then tock.

U: I can hear your breathing now. It was always plates before, and under plates I thought there is something wrong with you, some whistle.
T: That's my nose. That's been like that since I was about nine.

T: So that was the last one on that side. I'll want to keep them round on the other side if I can, and I can't, because that's where the edge is.

T: It's easier to lift my arm, anyway.
U: Which arm?
T: This one.

# wear.whole
T: It's all on again, the whole lot. That's not how I do buckles, though. I go over and under, and these are all just over.
U: I don't see anybody do it. You lie there, and then you have it on.

U: You make that noise again. From knee.

T: That shoulder was off. I heard it go.
U: I also heard it.

T: Oh, and that's back as well. I'd have been quite happy without that one.

# land.stones
U: That big one, somebody turned it over, or it fell off something, I don't know, but it should be other way up and I don't like to look at it.

T: You could get forty men behind that, or thirty and the horses.

T: There's a road on it, look.
U: That's crack.
T: It goes straight.

T: It's upside down, all of it. You could fall off that and you'd fall up. No, you wouldn't. I don't know what you'd do.

# land.view
T: How many of those are there?
U: Nine. One is behind.

T: I don't want to fight under those.
U: Fortress is on this side.

T: That third one's got a chip out of it. I don't think that's me, I've never been over there. Not that I know of.

U: If one of those falls it falls on next one, and then that one falls, and I don't know if they stop before they come to us.

# land.gates
T: What's it a door to?
U: Nothing. I can see out other side.

T: They've built that gate too big. You'd never get it shut, you'd want oxen on it, and where would you put them?

T: Can they get at us through there?
U: No, there's drop behind.

U: Last one is so small! That's gate for goat!
T: It's only further off.

T: It'd take you a day to walk through that, and there'd be somebody at the other end wanting to know what you'd got in the bag.

# land.field
T: It's the wind.
U: What wind? There's no wind here, there wasn't any since we came. It moved by itself, and you looked at your foot.

T: You couldn't mend that wheel. The rim's gone on that side.

U: I look at it, it stands. I look at you, I look at it again, and I think it was more to left.
T: It's a wheel, it's stuck in the ground.

# land.two
U: What did they do to this mountain?
T: I don't know what that is. It's come apart, and it's been like that for a bit.

U: There is mountain like that at home, same color. I don't talk to him.

T: My uncle did a pair of trousers like that once. You could see which side he'd started on.

# land.descent
T: What are all those lights?
U: I don't know. They're far down.

T: Is that where we came down? I don't remember it being that far. I remember a rope.
U: That was other side. And it had no rope, you were holding on to somebody's belt.

U: Somebody up there has table and chair, and he looks down here, and he sees one man with pot.
T: And a lot of the others.

# land.three
U: One of those stones is missing. Left side, third. No. Now I don't find him, wait, I start again.

U: Do I say hello?
T: To stones?

T: Who stood them up? You'd need ropes and about thirty men, and a lot of beer.

T: I got as far as counting their hats, and then one of them hadn't got one, and I had to start again from the other end.
U: They have no hats. It's snow.

# land.stair
T: That top step's coming off. If you were up there you'd want to keep in by the wall.

U: First step is broken.
T: Everybody treads on the first one.

T: If you were up on top of that, could you see the Well?
U: I can see it from here.

T: Whoever did that was all right for the first few, and then I think he had to go somewhere, and he let the boy finish it.

# land.count
T: You'd never get up there. Not even with a ladder.

U: Did you make those, up there, when I slept?
T: No. Mine are down by the Well, and they're only about that long.

T: They've got the last one crooked.
U: So is yours.

U: So it's four, and one across, and four, and one across, and somebody stood there and did that, and where did he stand?

# light.out
T: Did you see that light go out? It sort of went small first. I thought it was me.
U: Which?

U: It's darker up there.
T: On the left, yes.

T: Was that us?
U: Was what us?
T: That light. It went when the big one came down.

U: Another one is out! I was looking at it, I said to myself, now I look at that one, and it went out!

U: I told you it would go out.
T: You said no such thing.

T: It's got darker over there, or it's my eyes.
U: No, one is out.

T: That one's gone out. I don't suppose anybody'll go all the way up there with a new one.

T: Which one was it that went?
U: Third, from this side.
T: That was the good one.

T: I was looking right at it, and I turned round because you said something, and when I looked back it'd gone. What was it you said?
U: Nothing. I asked what's for eating.

U: Before it was dark one, light one, light one, dark one, and I had song for it, and now it doesn't go with song.

# light.back
U: That one was dark last time. Second from end, by that thing like nose.

T: Somebody's been up there. That was out, I put that out, I stood here and I said there's another one.

U: One more is burning.

T: Is that one new?
U: No. That one you put out.
T: Did I do it wrong?

T: I could've sworn we'd done that one. I remember doing it because that was when I had the cramp.
U: It's burning. You can have cramp again.

# light.last
T: That's all of them out. I can't see a thing up there now, I couldn't even tell you where the top of it is.

T: That was the last one.
U: Are you sure? There's small one on right.

T: Nine, I make it. I went along twice.
U: I also counted, and I also have nine, and I started from other side.

U: Now there's nothing up there. I looked at them so long, and I had one I liked, and it's gone also.

# part.duty
T: I'll stay over on this side. Chana's got that one.
U: Chana isn't here.
T: I know that. I'll stay on this side.

T: Two of the big ones, and one I thought was down and then it wasn't. And I didn't see where the last lot came up from. Ishar'll ask me that.

U: How long do they take, usually, others?
T: It's never the same. I'd been here ages once before Vedel turned up, and I'd been round the whole place, and she said had I not seen her stick.

T: You'll have to back me up about that one. The size of it. Kalak'll say I'm making it up.

T: If they get here and I'm down the far end, you shout. Anything. Shout Taln.

# part.alone
U: You go round that place every time. There is nothing there.
T: That's Chana's bit.

U: You didn't say today how many it was.
T: No. I'll do it later.

T: If I sleep when it's quiet, and stay up this end the rest of the time, I can manage it by myself. I think so.

T: You can just say left. I know I've been saying Chana's.

T: If it was one of them that got held up, all right. But Kalak can't stay in one place for five minutes, I'd have seen Kalak by now.
U: Maybe he is stuck. It's big, this place.

T: I did that side as well today. It's not any worse than this side. It's a bit steeper.

# part.flat
T: Left one, then that one, then back here. Left one, then that one, then back.
U: You did left one already.
T: Then that one.

U: When they hit you, you don't shout now. Before I always knew from it how bad it is.

T: His foot's wrong. He's putting it down on the side.
U: Whose foot?
T: That one.
U: That is your foot.
T: Well, it wants looking at.

U: You slept. You walked whole time and you hit two of them, and you were asleep, I called you and called you.

T: Nobody goes in the Well. That's all it is, there isn't anything else to it. You stand here and nobody goes in.

U: Your hand is open on back side, there, by thumb.
T: It shuts.

U: You didn't eat again.
T: He had something before.
U: Who had?

# part.over
T: Nine of the copper and one of tin. And weigh it, don't go by the look of it.

T: You dig them below the camp, never above it. I've seen it done above.

T: Start them on spears. They'll ask you for swords. Don't let them have swords, not for the first month.

U: I know all of it now. Ask me something. Ask me about copper.

T: Not if the mould's wet. It'll go off in your face. You put it by the fire the night before, and then nobody's to touch it, not even to look.

U: You say it when you sleep also, and then you say it quicker.

T: Half the time they won't have fire. You have to sit down with them and start from there, and it'll be raining, and they'll all want to have a go.

T: Get it in even if it's green. It doesn't matter, green's all right. Get it in, and get it up the hill, and then you can sit down.

U: Nine of copper.
T: And one of tin.

T: Get your shoulder in behind the next man's. No, behind it. And don't look down, you'll only see feet.

T: Somebody's got to go round and tell them. And all the villages, not just the ones on the road.

U: Today you had shields first and then copper. Yesterday copper was first.
T: Did I do the wells?

T: Show them how you sew it up. It's the same as a sack, really, only it's wet, and he'll be shouting. Vedel can do it. If Vedel's there she can do it.

T: And you tell them it's coming. You say that first, before the copper or anything. You go up to whoever it is and that's the first thing you say.
U: You had that yesterday also, and you stopped at same place.

T: There was more of it than that. There was a whole bit about wells.
"""


## Names to pieces; a piece is its lines, each [who, text].
static var _book: Dictionary[StringName, Array] = {}


static func book() -> Dictionary[StringName, Array]:
	if _book.is_empty():
		_book = parse(BOOK)
	return _book


## The pieces of a talk or a pool, or none.
static func pieces(name: StringName) -> Array:
	return book().get(name, [])


static func parse(text: String) -> Dictionary[StringName, Array]:
	var out: Dictionary[StringName, Array] = {}
	var name: StringName = &""
	var piece: Array = []
	for raw: String in text.split("\n") + PackedStringArray([""]):
		var line: String = raw.strip_edges()
		if line.begins_with("# ") or line.is_empty():
			if not piece.is_empty():
				out[name].append(piece)
				piece = []
			if not line.is_empty():
				name = StringName(line.substr(2))
				if not out.has(name):
					out[name] = []
			continue
		piece.append([LETTERS[line.left(2)], line.substr(2).strip_edges()])
	return out


## Talks he can give up, by the kit each goes to.
static func memories() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in TOPICS:
		if TOPICS[id].has("memory"):
			out.append(id)
	return out
