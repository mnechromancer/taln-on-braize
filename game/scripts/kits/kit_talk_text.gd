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
const TOPICS: Dictionary[StringName, Dictionary] = {
	&"horse": {"from": 0, "at": &"shelf", "tells": TALN, "word": "Horse.", "memory": "The gray horse", "kit": &"meteor", "enough": 4},
	&"shout": {"from": 0, "at": &"shelf"},
	&"strap": {"from": 0},
	&"day": {"from": 0, "at": &"watch", "tells": TALN, "word": "Going up."},
	&"left": {"from": 1},
	&"roof": {"from": 0, "tells": TALN, "word": "Roof.", "memory": "The roofs", "kit": &"meteor"},
	&"sword": {"from": 1, "at": &"gates", "tells": TALN, "word": "Sword.", "memory": "Kalak's sword", "kit": &"earth", "enough": 4},
	&"palm": {"from": 1},
	&"body": {"from": 1},
	&"bread": {"from": 1, "tells": TALN, "word": "Bread.", "memory": "Ash's bread", "kit": &"plague", "enough": 3},
	&"crack": {"from": 1},
	&"door": {"from": 1, "at": &"gates", "tells": TALN, "word": "Harl's foot."},
	&"hill": {"from": 1, "tells": TOAUMA, "word": "Shovels."},
	&"cousin": {"from": 1, "tells": TOAUMA, "word": "Your cousin."},
	&"knock": {"from": 2},
	&"recruits": {"from": 3, "at": &"quiet_field", "tells": TALN, "word": "Soldiers.", "memory": "The first thirty-six", "kit": &"summon", "enough": 3},
	&"mouthful": {"from": 3, "at": &"quiet_field", "tells": TALN, "word": "Boot in his mouth."},
	&"count": {"from": 2, "at": &"count", "tells": TALN, "word": "Wall."},
	&"who": {"from": 2},
	&"eels": {"from": 2, "at": &"descent", "tells": TALN, "word": "Eels."},
	&"sole": {"from": 2},
	&"guess": {"from": 2},
	&"nale": {"from": 3, "tells": TALN, "word": "Nale.", "memory": "Nale and the hay", "kit": &"earth", "enough": 4},
	&"thistle": {"from": 3, "at": &"muster", "tells": TALN, "word": "Thistles."},
	&"boots": {"from": 3, "tells": TALN, "word": "Boots.", "memory": "The boots", "kit": &"summon"},
	&"song": {"from": 4, "memory": "His grandmother's song", "kit": &"plague"},
	&"rain": {"from": 4, "tells": TALN, "word": "Rain.", "memory": "Jezrien in the rain", "kit": &"summon"},
	&"woman": {"from": 4, "at": &"parting"},
	&"keep": {"from": 4},
	&"pot": {"from": 4, "tells": TALN, "word": "Your grandmother."},
	&"oath": {"from": 5, "at": &"muster", "tells": TALN, "word": "Your oath.", "memory": "The oath", "kit": &"earth"},
	&"tooth": {"from": 5},
	&"chicken": {"from": 5},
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
U: On them?
T: To look after them. Me and two boys.

T: There was this gray mare that'd come back without her man, and nobody wanted to do her.
U: Why?
T: She bit, and she'd go round and round the post till she was wound right up to it, and then you had to go in under her and walk her back.

U: What was her name, this horse?
T: Nobody could tell me. It was on a list somewhere.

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

T: The next morning Nale was back about the hay again. He wanted to know had I thought of putting it up on something.
U: And had you?
T: Yes, I'd thought of it!

T: So about a month after that Nale says, there's to be ten of us, and we've got nine, and I've told them you.
U: Told them you for what?
T: That's what I said.

T: So I went round there that night and got Nale up.
U: Was he angry?
T: No. He gave me something to eat.

T: Two days we were at it, me and Nale. Somebody kept bringing food in and taking it away again.
U: Over this?
T: Over that, and then it was about whether you can hang a man for a cow.

T: I said to Nale, what if I don't? And he said, then we'll have to ask somebody else.
U: Who?
T: He didn't know.

# pot
U: What is it that you feed, in here with me?
T: It's a sort of starter. Like you'd have for bread, only you don't bake it. My grandmother brought it over with her.

T: My grandmother's lot could only take what they'd got on. So she had two dresses on, and the starter tied round her here.
U: How old was she?
T: Sixty. Sixty-odd.

T: My mother couldn't stand it. She said it was like living with a goat.
U: It smells like goat.
T: It doesn't.

T: It got in the well once, when I was six or so. Our whole side of the village was sick for a week.
U: From this?
T: She made me swear not to tell anyone.

T: You never give it meat, that was the main thing. She was very strict about that.
U: And what do you give it here?
T: Whatever there is.

# woman
U: She had you by arm. Do you remember this?
T: Who did?
U: She who brought me!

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

U: She who brought me had cart, and after that she had no cart.
T: What happened to it?
U: I don't know. I was asleep.

U: She did ask me. I want you to know this.
T: Asked you what?
U: If I come here. I said yes. I thought it was for one season.

T: Did she ever say why she'd come to me?
U: No.
T: You could have asked.
U: You also!

# recruits
T: The first lot I ever had was thirty-six. Somebody'd given me a list, but he'd written it down how it sounded.

T: I'd shout, feet, at that first lot, and they'd all look down at their feet.
U: Why?
T: I don't know why!

T: I had one who couldn't march, Dob. He'd go off on the wrong foot and then the whole row was wrong.
U: Put him in front.
T: I'm not putting him in front.

T: There were two brothers I couldn't tell apart, so I used to shout both names.
U: What names?
T: Edrin and Mott.

T: Harran was the quick one. He'd take the others through it again after I'd gone off.
U: You let him?
T: I told him to stop, and then they got worse.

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

T: So where were you, from there?
U: You go past him and it is two days more. There is river, and then some goats.
T: And then you?
U: No, then road.

U: At wedding he would not speak to me. All because I said to her family he is crumbling.
T: Was he?
U: On one side, yes!

T: Did you two ever make it up?
U: I sent somebody to him with message.
T: Saying what?
U: That he should look at his left side.

U: He is probably in sea by now.
T: You don't know that.
U: He was leaning when I left!

U: When you get out you can go and look at him.
T: At who?
U: At my cousin!

# bread
T: Ash did the cooking for a bit, when the cook was ill. We'd all said we'd take turns.

T: Ash did a loaf. She'd put it right down in the coals.
U: In coals?
T: Right down in them. It was black.

T: Nale had some more of the bread. Jezrien said he'd eaten earlier on.
U: And did he?
T: No.

T: Chana wouldn't touch the bread. She said she'd rather go without, and Ash heard her.
U: And then?
T: Well, there was a row.

T: Ash was good at drawing, though. She did all of us one night, round the fire.
U: Do you have it still?
T: No. Kalak had it, I think.

# sword
U: Didn't you have good sword before?
T: I've had lots.
U: From Kalak.
T: Oh, that one.

U: And where is it now, this sword?
T: It's in a river.
U: What river?
T: By where the old ferry was.

T: Kalak kept asking to see the sword. He wanted to look at the edge.
U: And what did you say?
T: I said I'd left it with the horses.

T: In the end I told Kalak the sword'd been stolen.
U: Who stole it?
T: I said I didn't know who.

T: Somebody put a lock on my door after the sword went.
U: Who did?
T: Kalak. He came round with his tools.

T: He knew about the sword the whole time, Kalak. Chana had told him.
U: So why did he put lock?
T: I never asked him.

# crack
U: Something is wet.
T: What is?
U: In here. I am sitting in wet.
T: Hold on, let me look. Oh. There's a crack in it.
U: In pot?
T: Down by the bottom, on the left side. It's not very long.

U: This crack is because you jump.
T: It's not because I jump. I've been jumping for years.
U: Yes! For years! And now there is crack!

T: I could put some mud in that crack.
U: What mud? There is no mud here.
T: Well, ash then, if I wet it first.
U: With what do you wet it?
T: What do you think?
U: No. You will not do that.

T: I've put some ash in the crack. Don't touch it for a bit, it's wet.
U: How long?
T: I don't know. Till tomorrow.

T: Do you want to go on the front for a bit? The crack might dry out.
U: Can you fight like this?
T: I can try it.

T: I picked up some of that black stuff, off the big one that came down. It goes soft if you warm it up.
U: What is it for?
T: Your crack.

T: Is it dry in there now?
U: Yes.
T: Good. Let me know if it isn't.

# knock
U: Somebody is knocking under floor.
T: Where?
U: Not here. Back by that tall one, with top off.

U: It's knocking now.
T: I can't hear it.
U: Stand still.
T: I can't, they're right behind me.

T: I think I heard that knocking.
U: How many?
T: Four, I think. Four and then a gap.
U: Before, it was three.

T: Have you heard that knocking any more?
U: No. Not since that Fortress came down.
T: Maybe that's what it was, then.

# keep
T: You could take a turn at keeping watch, you know.
U: I always watch.
T: I called you three times and you didn't say anything.

U: Wake up. Wake up!
T: What is it?
U: They're coming! I don't know how many. Get up!

T: There's nothing there.
U: There was.
T: Where?
U: By that stone. It was as big as you.
T: I think it was that stone.

T: I'll watch the first half and you can watch the second, if you like.
U: How do I know when it's half?
T: I'll tell you.
U: Then you are awake also.

# who
U: Which one is Chana?
T: The tall one. She did the gate, mostly, her and Nale.
U: What gate?

U: Jezrien is king. So he says where everybody goes.
T: Him or Ishar. It was usually Ishar.
U: Ishar is king also?
T: No.

T: Pailiah used to read to us if it was raining.
U: Read what?
T: Whatever she'd got with her. I went to sleep, mostly.

U: And when you were sick, who did you go to?
T: Vedel. Everybody went to Vedel.
U: And if she is sick?
T: I don't remember her being sick.

U: You never say anything about Battar.
T: Don't I?
U: No.
T: I didn't know her that well. She was with Ishar a lot.

# count
T: I used to scratch one in every time they stood me up again. On the wall, about here.
U: What with?
T: A stone.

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
U: You talk of your nine like they went to get water.
T: Well, how do you want me to talk?

T: Vedel wanted to build a house. She'd picked the place and everything.
U: Where?
T: Somewhere by the sea, I think.

U: Me, I would be angry.
T: I know you would. You're still going on about that wedding.

T: Pailiah had this cough, all that last week. Vedel gave her something for it.
U: What?
T: I don't know, some leaf.

T: Do you think they're all right?
U: Who?
T: The others.
U: I don't know. How can I know?

# oath
U: What did you say to Honor?
T: When?
U: When you took oath!
T: I said all right.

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

U: Whose hat was it?
T: What hat?
U: On roof! You went up for hat.
T: Oh. My uncle's.

# day
U: We could go up for one day.
T: Up where?
U: Home! One day, and then we come back.

T: There's got to be one of the ten of us down here or they all go up, that's all it is.
U: I am down here.
T: You're not one of the ten.

U: So one of others can sit here, for one day.
T: They've gone home.
U: Then tell them to come back.
T: How?

T: They go in at the Well and they come up in somebody's field. They came up all round a man once who was cutting his hay.
U: With scythe?
T: I suppose so. I wasn't there.

U: Put stone on Well, and then we go.
T: I did put a stone on it, and they had it off again by the morning. You picked it.
U: I said other one.

T: The last time they got up there it took us eleven years to get them back down, and there was one we never found.
U: Which one?
T: I don't know, do I? We never found him.

# strap
U: It's slipping.
T: The strap?
U: All of it. I'm going down on this side.

T: Is that better?
U: It's too tight now.
T: It has to be tight or it'll slip again.

U: You can't tie it like that. It comes off when you jump.
T: I'll put another turn on it.

U: Can you put me more to back?
T: I can't reach you there.

T: That should do it. Tell me if it goes again.
U: It's already going.

# palm
U: What is with your hand?
T: I can't close it all the way.
U: Then use other one.

T: Can you see if there's something in it? At the back, here.
U: There is something black.
T: Right. Look away, then.

T: I got it out.
U: What is it?
T: Just a bit of stone.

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
T: I know. It was finished.

# left
U: When I say left, which left do you think I say?
T: Yours. You're on my back, so you're looking the other way.
U: I turn it round for you! Before I say it I turn it round!

T: Is that what you've been doing all this time?
U: From first day.

T: You say left and I'll take it as my left.
U: That is what you do now!

# song
U: No, it goes down there.
T: What does?
U: Your song, in middle. You went up.

T: How did it go, then, when it went down?
U: I don't sing.
T: Just that bit.
U: No.

T: There's another verse. I've only got half of it.
U: Which half?
T: The beginning.

# rain
T: It ought to be raining at home.
U: Why now?
T: It always does, after the harvest.

T: Jezrien and I got caught in it once, out on the flat, no cover anywhere. We just ran.
U: Who was first?
T: He was. He's got long legs.

U: It was good for me, rain. After, I was clean, and all little plants came out on me.
T: Did it tickle?
U: No.

T: Do you think it's rained up there at all?
U: On me? It rains every day in summer.

# tooth
T: Feel that.
U: Feel what?
T: That tooth, it's back. It's the same one.

U: Leave it alone.
T: I'm not doing anything.
U: You push it with tongue.

T: I might have it out again.
U: With what?
T: I don't know, string.

# boots
T: I owed a man for a pair of boots. I'd told him I'd be back at the end of the week.
U: How much?
T: Four. No, it was five, he'd done the heels.

U: He is not waiting for it.
T: I know he isn't.

T: They were good boots, too.
U: What happened to them?
T: Jezrien borrowed them.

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

U: I was big. I could sit down in valley and see over both sides.
T: Which valley?
U: You don't know it.

U: In here I can't put my leg out.
T: You haven't got a leg.

U: There was goat who always stood on same place.
T: On you?
U: On me! Right here!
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
U: Look at this one! What is he for? He has arm like wet branch! Go home!
T: He can't hear you.
U: He looked!
T: He looked at me, I've just hit him.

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
T: I got bitten on the eye once. Right on the lid! I was carrying one end of a door.
U: Did you put down door?
T: I put it down on Harl, yes.

U: What was it that bites on eye?
T: I don't know, some beetle. They were living in the door! Nobody'd told us! You don't look, do you, somebody gives you a door and you carry it.
U: I'd look.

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

T: My uncle did it, with the eels. He'd got four barrels by the end, and a hat. People used to come from right over the other side of the river just to shout at him.
U: Why?
T: Well, they weren't eels, were they!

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
U: Why?
T: I don't know, it was raining.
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
U: Could you what? Who are you talking to?

O: Nobody would blame you, you know.
T: For what?
U: What, for what? I was asleep.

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
U: You don't remember horse?
T: Which horse?
U: Your horse! Gray one!
T: I never had a horse.

T: Did I use to have a dog?
U: Horse.
T: Oh. What sort?

U: Gray horse, she bit two captains and priest, and you fed her every morning with your hand flat, like this, and you tell me you don't know any horse.
T: No. It sounds like somebody who knew what he was doing.

# after.nale
T: Who was it put my name down for this?
U: Nale.
T: I don't think I ever spoke to him.

U: You and Nale had argument about hay.
T: Did we? I thought he did the law.

T: This man Nale, you keep bringing him up, and I keep thinking I owe him something. Is it money?
U: Hay.

# after.song
T: What's that you're singing?
U: It's your grandmother's. You sang it here.
T: It's nice. Is there any more of it?

U: You used to sing.
T: What, me?
U: Every time you fed pot.

U: I sing it, and you tell me where it goes wrong. It goes down, down, then there's goat in it, then up again.
T: I'm not the one to ask.

# after.recruits
U: That one walks like Dob.
T: Who's Dob?
U: He was at back. He couldn't march.

U: You had thirty-six.
T: Thirty-six what?
U: Soldiers! With wrong names!

U: First you had thirty-six, and then you had thirty-five, because one was only somebody's brother who came with his lunch, and you shouted at him whole day.
T: He must've thought I was off my head.

# after.bread
U: Ash made bread for all of you, and it was black.
T: Was it burnt?
U: Yes, it was burnt! That's what I am telling you!

T: Ash, was that the tall one?
U: That was Nale.

T: I've got a taste in my mouth like somebody's set fire to a loaf.
U: That's Ash.

# after.sword
U: Somebody made you sword, and you lost it.
T: That's not like me.
U: And then you told him it was stolen.
T: Did he believe me?

T: Kalak never gave me anything, did he?
U: He gave you sword and lock.
T: What did I want with a lock?

U: You had sword from Kalak, very good one, with little letters on it, and you dropped it in river and you said thief, thief. I wasn't there. But you told it like man who dropped it.
T: Well, it'd be no good now, would it. It'd be all rust.

# after.roof
U: You used to go up on roofs, when you were small.
T: Who told you that?
U: You did.
T: I don't like heights, though.

T: Who taught me to do that?
U: To jump? Nobody. You fell off roof.

U: You went up there for hat.
T: Up where?
U: On roof. When you were small.
T: What did I want with a hat?

T: I was up there just now and my legs went. They've never done that, have they?
U: You were on roofs when you were small! All day! They had to throw your dinner up.

# after.rain
U: You ran in rain with Jezrien. He was first.
T: Jezrien ran?

T: Is that rain?
U: No. That's them, they come up road.

U: So Jezrien, he has long legs, he's in front, and you come behind with your boots full, and it's all coming down, and you two laugh like donkeys. No?
T: It doesn't sound like him.

# after.pot
T: What's this on my back?
U: It's pot. You have to feed it.
T: Feed it what?

U: Did you feed pot?
T: What pot?
U: On your back!

# after.name
U: Taln. Taln!
T: Are you talking to me?

U: What is your name?
T: Hang on, I know this.
U: Taln.
T: Yes, that's it.

T: If somebody asked me, I could say I've got it written down somewhere and I'd have to go and look.
U: Nobody asks here. It's Taln.

# after.far
U: You didn't say about feet.
T: What about feet?
U: When they start, you always say about feet.

U: Talk to me about something.
T: What about?
U: I don't care. Beans.

T: Haven't we done this one?
U: Yes.
T: I thought so. Is it up and then across?

T: Sorry, who are you?
U: Toa'uma.
T: Have you been here long?

U: What did you do before you were soldier?
T: Was I a soldier?

T: Did I say thank you?
U: To who?
T: I don't know. Somebody gave me something.

U: I say it and you say if you know it. Hill, buckets, goat, man with bad ear, soup. Which ones?
T: Soup. And I've heard about a goat.

T: You were telling me something and I was listening, I was, and then that big one came over the top, and now I've only got the end of it. Something about a gate.
U: It was long one. I start again when it's quiet.

# after.oath
U: You did horses first, and then you said yes.
T: Yes to what?

T: Whose idea was all this?
U: You ask me? I came later.

U: He came when you had bucket in each hand, and he talked, and you didn't put buckets down, you told me that, and then you said yes with two buckets.
T: What did he want?

# after.boots
T: I think I owe somebody some money.
U: Five. For boots.
T: I haven't got any boots.

U: They're yours, you made such big noise about them. Five, you still have to pay, he had shop by bridge, he had one eye.
T: They're good boots.

# fewer.begin
U: There aren't so many of them as last time.
T: Good.

T: Is that all of them?
U: Some stayed home.
T: Where's home?

U: Not so many came this time.
T: No.
U: What is wrong with them?

# again.begin
U: This is same place.
T: Yes.
U: We were finished with it.

T: Does it look the same to you?
U: That stone was bigger, I think.

U: We did this one.
T: Yes. Not very well, though.
U: I thought it was fine.

U: You said we go on.
T: We will. After this.

T: Have I been here?
U: Yes.
T: I thought so.

T: Somebody's moved that.
U: Nobody moved it. You came from other side last time.

U: There are more of them this time.
T: Yes, I'd seen that.

T: It's all on the left here, if I remember.
U: Some is on right.

# more.begin
U: Did you sleep?
T: I don't think I did, no.

T: Which way was it?
U: Straight. You see road? That way.

U: Do you have everything?
T: What would I have?

T: I'll go up the left first and have a look.
U: And if nobody is on left?

U: I hear them.
T: Already?

U: I want to be in front this time.
T: You can't be in front, I've got to see where I'm going.

U: Go slow this time.
T: I did go slow.

U: Who is that, by stone?
T: Where?
U: No, he's gone now.

T: Have we got time to eat something?
U: No.

U: How many did you say?
T: I didn't say.

U: You go first?
T: I always go first. You're on my belt.

T: We should get going, I think.
U: Do we have to?
T: Well, I don't want them coming here.

U: Now where?
T: Left, I think. No, hang on, we've been left.

T: So he said if we went round by the mill we'd save half a day, only the mill had burned down and nobody'd told him, so we went straight past it and ended up at the sea.
U: Did you turn round?

U: And wall? Did you put wall back?
T: Some of it. The bit by the road. The rest wasn't really a wall any more by then, it was more somewhere you'd put a wall if you had the stones.

T: You go in front.
U: How?
T: No, I mean, I'll hold you out in front, and you tell me if it gets warmer, because I can't feel anything in this hand since that business with the ice.

T: I'm only saying, if there's another one like the last one, I'd rather we didn't do the thing with the stairs again. It took me most of the way up to work out which way up I was.
U: There are no stairs.

U: He was very big man, he had two dogs, they had same name, and when he called one, both came, so he only ever called one. It was clever.
T: What was the name?
U: I don't know. Dog.

T: What you want to do with a gate like that is you take the pin out at the bottom first. Everybody starts at the top, because it's easier to reach, and then it drops on their foot.
U: Did it drop on your foot?
T: It dropped on Kalak's.

T: They used to give us this bread, I don't know what it had in it. Sawdust, some people said. I saw somebody mend a cart with it once, and it was still on there in the spring.
U: On cart?

T: Ready?
U: No. What for?

T: It'd be about, let me think, it was the year with all the frogs. So that's before the bridge. And you weren't there yet, because I had that bag then, the one that leaked.
U: Which frogs?

U: Man who built this did not like people. You go up, you go round, you go up again, and then there is wall, and he sits behind it and he listens to you being angry.
T: Nobody built this.
U: Then who sits behind it?

T: I've been thinking about it and I don't think it was the soup.
U: Good morning!

U: First I was hill and it was quiet, then they came with road, then with houses, then somebody dug well, and then it was all buckets, day and night, buckets, and somebody's aunt.
T: Whose aunt?

T: You know when you put your foot down for a step and there isn't one?
U: No.
T: No. Well, it was like that, only it was the whole floor, and I had a tray.

U: What did he say? He talked so fast. He said something with fish.
T: He said have we got the time.
U: No, there was fish in it.

T: Hold that. No, you can't, can you. All right, I'll hold it, and I'll hold you, and if anyone comes I'll just have to kick them.

T: There's a way of doing it where you don't have to bend down, my uncle did it like that, but he had very long arms. People used to come and look.
U: At arms?
T: At all of him, really.

U: I had dream.
T: You don't sleep.
U: I had it anyway! There was door in me and you went in and out, in and out, and each time you left it open, and I said Taln, door, and you said yes yes.

T: How long have we been up?
U: You have been up. I am in pot.

# more.fortress
T: Mind, there's bits still coming down.

U: There's one climbing out.
T: Where?
U: At back. He has no arms, let him go.

T: Is my ear bleeding?
U: Which one?
T: This one.
U: Little bit.

U: That took long time.
T: Well, it was a big one.

T: Hang on, I've got dust in my eyes.
U: They're coming from front. Turn round.

U: They have blankets in there.
T: How many?

U: You can stop hitting it now.
T: Is it down?
U: It's down long time.

T: Which one was that?
U: What do you mean, which one?

T: I thought it'd be harder than that.

U: What did it say?
T: Who?
U: Fortress. It said something, when it went.

T: Was there anybody in it?
U: Not now.

U: Again?
T: No, I think that's it, it's only settling.

T: Where's the rest of it?
U: Some is on road.

T: I had it a minute ago. I put it down when they came over the edge, and I thought, that's a good place for it, I'll remember that.
U: Put what down?
T: The, what do you call it. The long one.

U: Six came from there. Then nobody. Then two, and one of them had no arm, so I don't know do we say two.
T: Say two.

U: You are bleeding on me.
T: Where? Oh. That's old.
U: It's wet!

U: I liked other road.
T: What other road?
U: One we didn't take!

T: I can't have been asleep, because I remember thinking, I mustn't fall asleep, and then it was light and somebody had gone off with my boots.
U: Who?

T: Not that one. The one next to it. No, sorry, you were right, that one.
U: I said nothing.

T: She told me what it was called, and I said it back to her, and she laughed so much she had to sit down. So I never used it after that. I just pointed.
U: What did you say?
T: I don't know! That's the trouble.

U: How long do we stay here?
T: Until I can lift this arm up past here without it making that noise. Listen. Hear that? It's like somebody sitting on a basket.
U: I hear it.

T: You take the first lot and I'll have a sit down.
U: Ha!
T: I mean it. Five minutes.

U: There was well there too, but it was real one, with bucket. And every summer some fool goes down after bucket, and then you need rope for fool.
T: Did they get him out?
U: Which one?

T: If I'd known we'd be here this long I'd have brought the other hammer, which is no good for hitting anything, but it's got a hook on the end, and you can hang things off it.
U: What things?
T: You.

U: What is that on your back?
T: What does it look like?
U: It has legs.

T: I don't mind the hitting. It's getting up again after, and there's always one of them that waits until you've got one knee under you and then he comes and leans on you.
U: I saw him.

T: You don't put salt on it, you'll have it running for a week. You put, oh, I forget, she had a word for it. It was yellow, and it stank, and you weren't to lie down.
U: And did it help?
T: I didn't lie down.

T: Do you remember what we said we'd do if it got to this? Because I remember that we said something, and I remember where we were standing, and I remember I was eating.
U: We said go home.
T: No, it was more than that.

T: Whoever's got the key to that should be made to come and stand here.

T: So we've got that one done, and there's the one on the other side, or did we do that? I keep seeing it with the top off, but that might've been last time.
U: It has top.
T: Then it was last time.

U: That was good, with elbow.
T: That wasn't on purpose. I was trying to get my hair out of my eyes and he sort of ran into it, and then I thought, well, he's down now, I'm not going to say anything.

T: I'd give a lot for a chair.
U: How much?
T: What have I got? There's the hammer, there's you, there's the bit of string.

U: You say "nearly there" since first stone. I counted. Nine times you said it, and once you said it when we were going other way.
T: We were nearly there, though.

T: Don't sing now. Don't. I know you want to, I can feel it buzzing through the strap, and I've got to think which of these is going to fall on me.
U: It's not song. It's that one, it falls.

U: Is it true they buried him with it?
T: Who told you that? No. They couldn't get it off him, so they had to make the box a funny shape, and then it wouldn't go through the door.

T: Where was I?
U: On your back.
T: Before that.

# more.held
T: I need to sit down.
U: There's stone behind you.
T: Is it clean?

U: They go home.
T: Let them.

U: Your hand is open again.
T: It's only the top of it.
U: Put something on.

T: Somebody ought to have a look at that wall before the next lot.
U: Who?
T: Well, me.

U: You can stop now.
T: I'm only getting my breath.
U: Then sit.

T: Where's everybody gone?
U: Behind hill. They'll come back.

U: Eat something.
T: What is there?
U: There's that thing from before.

T: I've got something in my shoe.
U: Stone?

T: Did we get them all?
U: No. But they go.

U: What is that on your foot?
T: Where? Oh. That's only ash.

T: We should've written down how we did that. I went left, and then something hit me, and then I don't know, it all went rather well, and I'd like to do that part again.
U: Which part hit you?

U: All of them! ALL of them! Did you see? That big one, he looked at you, he looked at me, and he thinks, which one first, and then boom, he is flat like, like, what is that called?
T: Bread?
U: No, thing under door!

T: Can we sit down now? I want to sit down on something that isn't somebody.
U: There is stone.
T: That moved.

T: My ears have gone. Say something.
U: What do I say?
T: Go on, say something.
U: I SAID, WHAT DO I SAY?

T: That's my good arm, too. The other one I can only do this with, look, and this, and if I do it like that it gets stuck and I have to go and push it against something.
U: Don't show me.

U: Who is that one? He is not from today.
T: Don't touch him, he's been there since I first came. I always think I'll move him, and then I think, no, he's how I know where the path goes.

# more.closed
U: Are you hurt?
T: No. Well, a bit.

U: We had them, at big stone.
T: Yes.
U: And then you went to look at other thing.

U: Don't lie down here.
T: I'm not, I'm sitting.

T: They came in from the side.
U: Which side?
T: I didn't see. Yours, I think.
U: It wasn't mine!

U: Get up, they come to look at you.
T: Let them look.

T: I had one hanging on my leg. I couldn't get back.

T: How many got in?
U: I stopped counting.

T: Which way did they come?
U: Over you.

U: Were you asleep?
T: No. I was on the ground.

T: I thought you were watching that side.
U: I watched! There was one, and I said, Taln, there is one, and you said, one's all right, and then it was not one!

T: It was going so well. It was going really well, and then I looked round to see how well it was going.
U: Don't look round next time.

U: You were on wrong side of it.
T: I know I was on the wrong side of it! I couldn't get to the right side, there were about forty of them on the right side!

T: Give me a minute. I'm not upset, I've got something in my eye, and it's, I think it's actually a bit of him.
U: Which one?

U: So. Again.
T: I'll need my boots first.

T: Next time we do it the way you said.
U: What did I say?
T: I don't know, I wasn't listening, but it had to be better than that.

# way.begin
T: We're doing all of them this time.
U: All nine?
T: Yes.
U: Without stopping?

U: Do you know how far it is?
T: To the wall? No. I've never measured it.
U: You said two days once.

T: Have you got everything?
U: I have pot.

U: Why do we go down there again?
T: It's my wall.
U: It was there last time also.

T: If I go too fast you tell me.
U: I always tell you.

U: What do you do at wall when we come there?
T: Put one up, same as always.
U: And then?
T: I don't know. Come back.

U: So it's up, then over, then dark one, then one with steps, then your wall. I say it so one of us has it.
T: You've left out the gates.

# way.watch
U: You didn't lie down.
T: When was I going to lie down?
U: There was some time, after big one.

T: What was I doing?
U: You wanted to do your strap.

T: Is it my turn?
U: For what?
T: To keep watch.
U: You had it already.

U: You slept just now. You were standing up.
T: Did I?
U: Yes! I talked and you said nothing.

T: I had the strap off and I was going to put it back on, and then I sat down, and now I can't find the other end of it.
U: You do that every time you sit.

# way.shelf
U: Don't stand there.
T: I've only just got here.

U: You went through again.
T: Yes, I've got it all down my back.

T: It was all right this morning, that bit.
U: Which bit?
T: Where I'm standing.

U: I looked at this place last time and I thought, good, that's last time we look at it.
T: It's got a bit more wall than I remember.

# way.quiet_field
T: Which side are they on?
U: I don't know. I look out of same hole you put me in.

T: Can you hear anybody?
U: I hear you. You breathe loud.

U: Somebody is there.
T: Where?
U: I don't know where. It's smell.

T: They were on the right before.
U: That was other place. Here they come from everywhere.

T: If you hear one of them, just say. You don't have to be sure.
U: I say it, and then it's wind, and you make that noise with your nose.

U: It was better when they shouted. Then you know where they are, and you know they're stupid.

# way.parting
U: That one was nobody, that one also nobody.
T: Just tell me when it's somebody.

T: Did I get him?
U: Who?
T: There was one just there.
U: I saw two.

T: There's nobody on the left, is there?
U: There is big one on left!
T: Is there?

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

U: There is step.
T: Where?
U: There. You found it.

T: I can't see my hand.
U: Which one?
T: Either.

U: Don't put me down here. You won't find me.
T: I'm not putting you down.

T: I'm going by the wall. As long as I've got my hand on it it's on my left, and if it's on my left it's the way down. I worked it out.
U: It was on other side before.

U: I put stone by stone, in my head, so I know way back. Big one, sharp one, one that sounds empty. And then you go other way.

# way.muster
T: Where's he gone, that big one?
U: He fell over.
T: I'd only just called him.

T: Is that the same one as before?
U: No, that is new one.
T: He's got the same hat.

T: How many have I got?
U: Three.
T: I had six.
U: You had six when you asked first time.

T: They come up, they get about as far as that rock, and then that's it, that's all they've got. I can't get it out of my head that I'm doing it wrong.
U: You do it same as before.

# way.stair
T: Give me the other one.
U: What other one?
T: With the rocks.
U: They all have rocks.

T: What do you call that, when I go up and come down?
U: Jumping.
T: No, there was a name for it.

T: What's this one do?
U: Push it and see.

T: What was he called, the one with the cough?
U: You don't mean cough. You mean tooth.
T: Do I?

U: First it was stones, then it was green stuff, and now you only wave your arms.
T: I'm waiting for it to do something.

# way.count
T: Is it still full, the Well?
U: How would I know? I'm here with you.

U: Is it one more or two more?
T: What?
U: Places.
T: I've not been counting.

T: How much longer, do you think?
U: With that one? You did half. Maybe more than half.

T: I had it in my head this morning how many it was, and I said to myself, don't put that down anywhere, you'll only leave it there.
U: So where is it?

T: I'll do it now, and then I won't have to think about it. No. I'll do it after, or I'll only have to come back.

# way.held
T: That's that one. Come on.
U: You're bleeding on pot.
T: I'll wipe it when we get there.

U: How many is that now?
T: Four. No, five.
U: Which is it?

T: Have we been here before?
U: Yes.
T: Today?

T: My hand won't shut.
U: Which one?
T: This one. It did before.

U: You go wrong way.
T: It's down. It's all down.
U: There is wall in front of you.

T: Let me just do this strap.
U: They come already.
T: It'll take a minute.

U: You have something in your back.
T: Can you see what it is?
U: Long. Black.

T: Did you say something?
U: I said they come from left.

U: Drink something.
T: There isn't anything.
U: There was some in bag.
T: I had that.

T: I'm just going to stand here a second. I've got to get this boot off and see what's in it.
U: Do it quick. There's one looking.

U: I thought with that one, now he falls over, and you didn't, and then with next one I thought it again.
T: So did I, about there.

U: You left your belt.
T: No, I've got it here. That's not my belt. Whose is that?

T: I keep thinking it's about three more, and I thought that at the last one, and at the one before that, so I don't suppose it is.

U: Your mouth is open and nothing comes. You did that before also, by gates.
T: I was going to say something about my shoulder.

# way.deep
T: Uma.
U: What?
T: No, nothing. I thought you'd gone.

U: I said something to you.
T: When?
U: Just now. I asked how is your arm.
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

U: You are walking in circle.
T: Am I?
U: We passed that stone. That stone also.

T: Who's got the horses?
U: What horses?
T: Somebody's got to be with them.

U: Which leg is it?
T: I don't know. The one that hurts.
U: Lean on other one.

T: Uma, what comes after six?
U: Seven.
T: Seven. Right.

T: There was a man used to come round with eggs, and you'd hear him before you saw him, because of the wheel, and I could've sworn I heard that just now.
U: It's not eggs.

U: You said that already. You said it by steps, and you said it at last place, and now you say it to me like it's new.
T: What did I say?

# way.closed
U: You should have turned round.
T: When?
U: When I said turn round!

T: They were through before I'd got there.
U: I said they were on that side.
T: You said a lot of things.

T: We'll have to go back up and start again.
U: From Shelf?
T: From the Shelf, yes.

U: How far did we get?
T: I don't know. Down past the steps somewhere.

T: I should have stayed by the Well.
U: You were by Well.
T: Was I?

U: I shouted left, and you looked left, and then you went right, and I want to know what you were thinking.
T: I thought I'd left a wall there.

# way.end1
U: Is he dead, that one?
T: I think so. Stay away from it for a bit.

T: Is that all of them?
U: I don't hear anybody.
T: Well, listen again.
U: I listen. There is nobody.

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
U: I don't know. I only count mine.
T: You've got your own?
U: Yes. In here. On side of pot.
T: Since when?
U: Since long time. You never look in.

T: Have I got anything sharp?
U: You have nail.
T: Where?
U: Where you left it. In crack, by your knee.
T: Oh, yes.

# way.end4
U: It's crooked.
T: They're all crooked.
U: That one more.

U: Do it bigger.
T: They're all the same size.
U: So do it bigger!

# way.end5
U: It's long, this time.
T: What is?
U: Before they come.

T: I'm going to sit here a minute.
U: You sit on my strap.

# way.end6
U: You hear that?
T: Yes.
U: That's many of them.
T: Right. Where did I put the nail?
U: You have it in your hand.

U: They come.
T: From which side?
U: From side where we came in.
T: All right. Hold on, then.

# back.horse
T: She was gray.
U: Who?
T: The horse. She'd got one white foot, this one here.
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

T: He had me hold the screws for him.
U: What screws?
T: For the lock.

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
T: I've got nearly all of them now, the names. There's one I can't get.
U: Edrin?
T: No, he's one of the brothers.

T: Dob! Dob couldn't march.
U: Yes.
T: I've been trying to think of that.

T: Harl, Dob, Mett, the two brothers, Edrin, the one with the ears. That's as far as I get before I go wrong, and it's always after the ears.
U: Do them when you run. It's good for your breath.

# back.nale
T: It was about the hay.
U: What was?
T: Me and Nale. He had a point, actually, about the hay.

U: Why do you smile?
T: I was thinking about Nale and that cow.
U: What cow?
T: Didn't I tell you about the cow?

T: What he said was, you don't put it in wet, whatever anybody tells you, because it gets hot in the middle. And he's right, it does. I burned my hand on it once.

# back.boots
T: Five, I owed him.
U: I know.
T: I would like to pay him, you know.

T: They pinched a bit, to start with.
U: Boots?
T: You had to wear them in.

T: I went past his door on the way out, and he was sitting there, and I thought, I'll do it on the way back.

# back.song
T: It does go down there.
U: I said!
T: No, you were right. It goes down and then it goes up.

U: Sing it, then.
T: What, now?
U: When they are gone.

U: Now you sing it too fast.
T: She sang it fast. She had the washing to get in.

# back.rain
T: It was coming down so hard you couldn't see your hand. We thought it was very funny, I don't know why.

T: I was trying to think what was so funny, that time in the rain.
U: With Jezrien?
T: Yes. I can't tell you. You'd have to have been there.

# back.oath
T: I said yes, didn't I?
U: You said all right.
T: All right, then. I knew it was something like that.

T: He didn't even sit down, you know. I said all right, and he went off to tell the others.
U: And you?
T: I went back and finished the horses.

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
T: Leave him.

T: I'm going to stand here a minute. No, not there, it's gone there. Here.

U: My pot is full of ice. It came in at top when you landed on your back, and now it goes round when you walk.
T: Does it hurt?
U: No. It's loud.

# shelf.closed
T: What got past us?
U: Ones on left. You were busy with stone, and they walked round you.

T: I jumped too early.
U: You jumped on nobody. They were not there yet.
T: That's what I said.

T: I thought if I came down on the big lot first I'd have time to get round to the others. And then the floor went, and I was down there looking up at them going past.
U: So next time other ones first, and then big ones, and you look where you put your feet, and you don't do that thing with your arms.

# watch.begin
T: There won't be a break tonight.
U: Your strap is loose.
T: It's always like that.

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
T: I was getting my breath.

U: You went to sleep standing up.
T: I didn't.

T: I had my eyes open, I'm nearly sure I did, and I remember the first ones, and after that it's you shouting.

# gates.begin
U: They come through three gaps. One is always shut.
T: Which one?
U: You see when you're there. It glows purple.

T: Kalak would've put the wall further back.
U: So put it further back.
T: I haven't got the stone for it.

T: Shout when they move the gate.
U: I always shout.

T: Which of them's shut?
U: Wait. I can't see past you.

U: Listen. That's gate.
T: Which one?
U: Wait, it didn't stop yet.

U: I hear them move it. It goes like when somebody drags cupboard over your head, and then they stop, and then again.
T: Which way did it go?
U: I don't know, across.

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
T: I thought that end was going to go.
U: Which end?
T: That one, where it leans.
U: It isn't leaning!

T: Whoever built that wall can't have liked the job. I had my shoulder on it a minute ago and half the top came down my neck.

U: You can put your stones back now.
T: Back where? They came from all over. That one's from right down by the Well.
U: Then that one first.

# gates.closed
U: They changed it when you had your back turned.
T: They always do.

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
U: Four, and one who sits.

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
U: You could say thank you.

# quiet_field.closed
T: Didn't anyone see them coming?
U: I saw some. I thought it was same ones as before.

T: I was looking at the wrong lot. I'd got that one line lovely and straight, and behind it they just came down the road.

# parting.begin
T: Careful, half of them aren't there.
U: What do you mean, not there? I see them.
T: I see them as well. I went up to one just now and said mind out, and it was only, well, it was nobody.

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
T: It's gone right in.

# parting.held
T: Did you see some people, at the back there?
U: How many?
T: Nine.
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
U: What was on it?
T: Nothing. Grit.

# muster.begin
T: They won't last here. I'll have to keep more of them coming.
U: How long do they have?
T: About long enough to walk over there. Some of them do it twice, I don't know what it is, whether they walk quicker.

U: One of them asked me something.
T: What did he want?
U: I don't know, it was hill talk, I only know little bit.

T: I say the same thing to each lot, stay by me, don't run, and by the time I've got to don't run they've run, or they've gone.

U: That one was here before. I know him, he has ear like that. Why does he look at me like he never saw pot?
T: He hasn't. It's a new one.
U: It's same ear.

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
T: What do you call it, the one with the spikes?
U: What spikes?
T: They come up. Out of the ground.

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

U: Watch your feet, there's bits of it all over.
T: Bits of what?
U: Fortress!

T: That's the thing down, the tall thing, with the eye in it. What comes after that?
U: Big one. It sits there. You hit it, it gets up, and then you hit it more.

# stair.held
T: What's this place called?
U: It isn't called anything.
T: No, I know, but what do we call it?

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
U: How long?
T: Long enough. They'd gone by.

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
T: Have you got anything sharp?
U: What for?
T: I want to put one up.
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
T: So did I.

U: It's dark. I can't see your wall, I can't see you, I only hear you scratching.
T: I'm nearly done. This bit's hard, it always goes off to one side here.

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
T: There's a dog lives under that one.
U: Under fortress?
T: Well, he did.

T: That had another floor on it, I thought.
U: You broke it.
T: Did I? When?

U: They're coming out of back.
T: Have they got anything with them?
U: One is carrying other one.

# eleven.held
T: Is it still raining?
U: Not so much. You can go out.

U: Somebody is shouting at you from that house.
T: What's he want?
U: He says you stood on his wall.

# eleven.closed
T: How many got in?
U: I didn't count, I was with you. Many. Twenty.

# night
T: We had everybody in the one big house, and Nale had them all say their names.
U: Why names?
T: I don't know. It was his idea.

U: Did they say anything, when they came?
T: Not that I heard. Their mouths went a bit.

U: Did they come in?
T: One did. It was stood in the kitchen, and the cook thought it was Nale.

T: Kalak wouldn't have the shutters closed. He wanted to see his one when it came.
U: Did it come?
T: It came round about twice, I think. Then it went off up the road.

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

T: Are there any more of them?
U: Two. No, three, other one is behind.

# night.held
T: Go round and tell them it's all right.
U: How do I go round? You carry me.

U: This one here is still moving.
T: Where?
U: Here, by wall. It's his hand.

# night.closed
T: Who let them in?
U: Some old man. He thought it's you.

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

T: They'd brought all their things with them. There was a table.
U: On boat?
T: No, he wouldn't have it on. It was still there after, it was on its side in the mud.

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

T: You couldn't hurry her. There was a boy who walked in front with a bit of bread.
U: She ate bread?
T: She'd eat anything. She ate somebody's rope.

U: Why did they go on foot?
T: Well, there was only the one of her. The old people went up on top, and the pots.
U: They could leave pots.
T: You tell them that.

U: Did it snow?
T: Only on top. It was up to here, the last bit, and we had to dig her out.
U: With what?
T: Boards. They'd brought some boards.

U: What was that cloth for?
T: To keep the sun off. There was an old man up there who was sick if he sat in the sun.

U: How did they carry it all?
T: They had one animal, and she had all the pots.

T: They slept underneath her, when it was wet.
U: And she didn't step on them?
T: She didn't step on anybody while I was there.

U: How far was it?
T: It's two days. It took us the best part of a week, because they would keep stopping.
U: Why?
T: Well, to eat, mostly.

T: Half of them wanted to go round by the lake. They had it out right there in the yard, with everybody standing about.
U: So who decided?
T: I don't know, I was seeing to the rope.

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
U: Where did it go?
T: Down. There's holes in the bottom.
U: And then?
T: I don't know. It came back about dinner time.

T: They had a man who sat up on the roof and shouted when it was going.
U: How did he know?
T: He had a stick in it.

U: Did you eat fish?
T: Every day. Twice, some days.

U: Why do they live in middle of lake?
T: That's where the fish are.
U: They could live next to lake.
T: They said that's what the other lot did.

T: You want to keep your boots off.
U: Why?
T: They fill up. One of mine went down a hole.

U: How deep was it?
T: Up to your knee. Well, up to mine.

U: What did they do with all that fish?
T: Dried it. It was hanging up all over the place, you had to duck.

T: They put the old boats on top of the houses.
U: For what?
T: For a roof.
U: And if they want boat?
T: They've got other boats.

U: I don't like water.
T: It's only up to there.
U: There's hole in my pot.
T: Where?
U: At bottom. Every pot has it.

U: Were there big ones?
T: One. It took two of them to carry it, and then they had a row about whose it was.

T: You couldn't sleep there. It slaps against the posts all night.
U: What does?
T: The water.

U: Did you tell them to leave?
T: Twice.
U: And?
T: They said not before it had been out again.

U: Where did they get wood?
T: What wood?
U: For houses. I didn't see tree.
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
U: You're standing in lake.
T: I know I am.

T: Is it going yet?
U: Not yet. That man on roof just sits there.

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

T: That's another one for it to go down.
U: So it goes faster now?
T: I should think so.

U: Now everybody is wet.
T: They were wet before.

# lake.held
U: How many baskets is that?
T: Ask her, she's been counting.

U: They want you to stay and eat.
T: What is it?
U: What do you think?

T: Is everybody in?
U: Two are not. I see them, they're coming.

# lake.closed
U: There's nobody in that house.
T: Have you looked in the other one?
U: Yes.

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

U: Sky is black over there.
T: Over where?
U: Behind you. It's coming this way.

T: How long have we got?
U: Not long. Go behind big one, there.

T: That's wind. Get in behind something.
U: You carry me! You get in behind something!

U: There's another one coming.
T: Already?

U: Wind is turning. Go, go.
T: I'm going!

# past.storm_over
T: Has it gone over?
U: It's over hill now. There's still water coming down from roofs.

T: Are you wet?
U: Of course I'm wet!

T: Has that taken some of them off the road?
U: Some. There's one on roof.

# past.copy
U: That one jumped when you jumped.
T: Yes, I saw it.

U: He has same arm as you.
T: Which arm?
U: That one, he does same thing with it.

U: It came down where you were standing!
T: I wasn't standing there.
U: You were just now!

# past.boat
T: There he goes. How many's that?
U: Ten. It's always ten.

U: He's pushing off.
T: Did that woman get on, with the baskets?
U: I didn't see baskets.

U: One of them wants to get off again.
T: Well, he can't.

T: He's got them all down one end.
U: So shout to him.
T: He can't hear me from here.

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

U: She's running! Look, they're all running.
T: That's all right, let them.

T: I didn't know she could do that.
U: You fell next to her head.

# past.goes
U: It's going! Get away from hole!
T: Which hole?

U: Water goes! Walk other way!
T: I'm trying.

T: Hold on.
U: To what?

U: Man on roof is shouting.
T: What's he say?
U: That it's going.

# past.out
T: How long does it stay out?
U: Not long. Look how they run.

U: That one left basket and ran.
T: Is she all right?
U: She went back for it.

U: It's all mud here.
T: It's better on that side.

T: There they go.
U: Some have two baskets.

U: They're out. Where do you want to be?
T: Between them and that lot.

T: Did you see where she went, the old one?
U: Behind rock. She found some.

# bark.opens
T: It's down.
U: Yes! Run!

U: It's on its knees! Go now, what do you wait for?

U: Go for knee! No, other knee.

T: Come on, come on, while it's down.

U: Now, now, now!
T: I'm going!

T: Is it down?
U: It's down! Go!

U: Go round to side! It can't turn now!

U: Hit it where it's red!

T: How long have we got?
U: Don't talk! Hit it!

U: It fell over. Did you see how it fell over?
T: I see it, I see it.

# bark.rises
T: It's getting up again.

U: It's up. It goes to Well, it doesn't look at you.

U: Back to Well! Quick as you can!

U: It was on its knees this whole time, and now look!

U: It has one foot up.
T: Yes, all right.

T: That's all we're getting. Mind out, it's coming up.

U: It stands! Come back!
T: One more.
U: No!

T: It's up. Where's it off to?
U: Where do you think? To Well!

U: Taln, it looks at me.
T: It's not looking at you.

# bark.stone_near
T: It's got about thirty paces left.
U: So stop counting!

U: Hit it now! Not after, now!

T: Somebody get in front of it.
U: Who? There's only you.

U: Leave little ones! It's nearly there!
T: They're on my leg.

T: Legs. Go for the legs.
U: Which one?
T: Any of them!

U: I count its steps. You want to know how many?
T: No.

T: Is that the Well it's looking at?
U: What else?

U: Two more steps and it's in.
T: Ten, more like.

T: It'll have to slow down for the ditch.
U: What ditch?

# bark.hand_near
U: It's nearly at Well!
T: How near?
U: Near! Near!

T: How's it got that far?
U: You let it!

U: It's going in! Taln, it's going in!
T: It's not in yet.

# stone.trod
T: It trod right in the middle of it.
U: I saw. I was on your back.

U: You hit it in same leg all time.
T: That was the bad one.
U: Well, it walked on it.

U: It didn't even stop. It put foot in and stood there.

T: I was round the back of it.
U: Why were you at back?
T: That's where I came down.

U: It's sitting in Well now.
T: Let it sit.

# stone.closed
T: I thought it'd go down.
U: It was nearly down.
T: Well, it wasn't.

U: You should have gone in front.
T: And done what?
U: I don't know. Stand there.

T: How long was it up for?
U: Long. You had time.

U: One more hit.
T: You don't know that.
U: One! I felt it in stone.

U: I shouted. Did you hear me?
T: I heard you. I was up in the air.

T: What did it want to come this way for?
U: It always comes this way.

T: Next time we leave the little ones alone and get on it sooner.
U: You said this last time.
T: Did I?

# bark.ram_opens
T: That one's not kneeling. Is it getting up?
U: It's up! It has four legs, this one.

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
U: I see that!

U: Look, it can't get out. Go!

U: Go behind it, quick!

U: All eyes are open! All of them!

T: How long's it going to stay like that?
U: You ask me now?

U: Ha! Pull, pull!
T: Are you talking to that thing?

T: Is it stuck?
U: Stuck, yes!

# bark.ram_met
U: It doesn't look where it goes.
T: No, it's all head.

T: Did you feel that?
U: I'm in pot. I hit my head on lid.

U: Put another one there! Same place!
T: With what?

# bark.hand_opens
T: What is that?
U: I don't know. It wasn't there when we came.

T: There's more of it under the ground.
U: How much more?

U: Go round it!
T: Which way round?
U: Any way!

U: Nine. I counted twice.

U: Don't stand on it.

# bark.hand_rises
T: It's gone down again. Where's it headed?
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
U: Not soon. Go!

U: That was loud.
T: Your lid's off.
U: Put it on, put it on.

U: What was that?
T: It hit something.
U: What did it hit?
T: Does it matter?

# bark.hand_open
U: Do they always open like that?
T: First time I've tried it.

U: Next time you say something before!
T: I said hold on.
U: You said nothing.

U: You didn't say we go in there!
T: I didn't know.

T: Is it dead?
U: No! It's only open. Hit it!

# bark.down
U: You were gone long time.
T: How long?
U: Long. They're all over there now.

T: Who hit me?
U: Big one, on your left. I said left.

U: Get up! They are at Well!
T: I'm up, I'm up.

T: Not that arm again.

T: Did I drop you?
U: You fell on me.

# bark.well_low
U: Well is going out!
T: I can see that.

U: Leave that! Leave all of it! Go to Well!

U: Look at Well! Taln! Look at it!

U: There's only little bit left in it!

U: It's nearly out!
T: I'm coming, I'm coming.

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
T: I know I am.

T: How far back is it?
U: Far. Go under, it's quicker.

U: Back! Back! They're nearly in it!
T: Which side?

# bark.quiet
U: Hey! You with no neck!
T: Which one?
U: By that stone.

U: Porridge is back.
T: Who?
U: Big one, on left. He was here before.

U: Nobody could climb me. Nobody!
T: What about that goat?
U: This was very good goat.

T: What's that noise?
U: I am singing.
T: Oh. I thought it was one of them.

T: Sit down a minute, if you want.
U: I'm sitting.

T: Is it over?
U: No. They are standing in road, talking.

T: Let me see to this strap.

U: You have something in your hair.
T: What is it?
U: I don't know. Black.

U: How many was that?
T: Don't start.

U: What are you looking for?
T: I had a bit of string.

U: One is lying there and he looks at you.
T: He's all right. He can't get up.

T: My back's gone.
U: Again?

U: It smells here.
T: That's them.

T: Move over, you're digging into me.
U: I'm in pot!

U: Do you know this song?
T: You're not singing anything.
U: In my head. Do you know it?

T: I can't get this open.
U: Use teeth.

U: Is that yours?
T: I don't think so. What is it?

U: Is it broken?
T: It was broken before.

U: Who said this?
T: You did.
U: When?

T: From here?
U: From there. Here you can't see anything.

T: Which arm?
U: Other one. It hangs.

T: What do they want with that?
U: I don't know. They carry it.

T: How far?
U: To big stone and back.

U: Why do you stop?
T: I thought you said something.

T: Still?
U: Still. He only walks round and round.

U: You want me to count?
T: No.
U: I counted already.

U: Did he look?
T: No.
U: I think he looked.

U: Which one was first?
T: The small one. No, that was yesterday.

T: Like this?
U: More up.
T: That's as far as it goes.

T: Is it wet?
U: No.
T: It feels wet.

U: What did you put in there?
T: In where?
U: In my pot!

T: Since when?
U: Since you jumped. It's been loose since you jumped.

T: Me?
U: Who else? You sing it every time you go up. It's always same bit.

T: Did we have breakfast?
U: You ask me this every day!
T: Well, every day I think we might have.

T: Is that them or is that you?
U: Is what me?
T: That grinding.

T: Wait. Wait, wait. I thought I heard my name.
U: I said it.
T: Why?
U: I wanted to see if you are awake.

T: Left a bit.
U: You talk to me?
T: No.

U: There is something on your shoulder. No. Other one. It was there before also, but it was smaller, and I thought it is part of you.

T: Do you ever get so you can't tell if you're hungry or if you've just been hit?
U: No.

T: You can tell a lot from how they stand. That one's been standing there since we got here, and he hasn't shifted his weight once, so he's either very good or he's stuck.
U: He's stone.
T: Oh, he is.

T: When I was at the, um. With the tall fellow. You weren't there. Never mind.

U: How is knee?
T: Which one?
U: One you don't talk about.

T: I knew a man who could whistle with a mouthful of water. That's all he did. And we still put him on the list every time, because nobody wanted to be the one to tell him.
U: What list?

U: Go slower! I am full to here, and every time you step it goes up, and it goes in place where I talk, and then I, blub, you see? You see?
T: Sorry.

T: If I put you down here for a second and went and had a look round that corner, would you be all right? I wouldn't be long.
U: No.

U: He comes, he looks at Well, he goes again. He comes, he looks. I think he forgot what he was sent for.

T: It's all down my side. It's either yours or it's mine.
U: Smell it.

T: I had a good one, a really good one, it fitted your hand, and I threw it at somebody, and that's the last I saw of it.
U: Stone?
T: Yes. You don't get many like that.

U: I say it now, before I forget. When you turn left you always turn too much, and then you turn back. Every time. That's all.

T: There's a bit where it doesn't hurt, if I lean like this, only then I can't see anything.

U: I was thinking about spoon. You had spoon, wooden one, and then you didn't have it, and nobody said one word about it.
T: I lent it to somebody.

T: They all do that, have you seen, they get to about there and then they slow down, and they sort of bunch up. I think it must be soft just there.

T: I'm not asleep. I'm just doing one eye and then the other one.

# bark.kit_bearer
U: You won't get through slab. Go round him.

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
U: Where?
T: There. On the road.

T: Did it get them?
U: Some. Rest went round other side.

U: Do next one! Next one!
T: I've got to get up first.

U: That was standing there very long time.
T: It'll be back up in a minute.

T: I only leaned on it. All right, I leaned on it quite hard.

# bark.perch
T: Keep still, will you?
U: I don't move. It's you.

U: I don't like up here.
T: It's not that high.
U: It's high for me.

T: They can't get up here, can they?
U: No. They walk past.
T: Past where?
U: To Well! Where else?

U: They're going by!
T: I see them.
U: So shoot!

T: How do I get down?
U: Same as you came up.

U: So now we're up here, and they're down there, and they go where they want to go, and you stand here and you breathe.
T: I'm getting my breath back.

# bark.nine
U: It dropped one on them!
T: Good. That side again, then.

T: How many has it got left?
U: I can't see back of it.

U: Don't stand there!
T: Where?
U: There! Where you stand!

U: One stone came down and there were five of them under it, and then there was only stone. I like this Fortress.

# bark.round_meets
T: Do they ever stop?
U: I watch it now. No.

T: How do you get in there?
U: Between! You wait, then you go.

T: Can we leave that one?
U: No! It sits on road!

U: Don't stand there! Stone comes round!

# bark.round_inside
U: Now they go round us!
T: I know. Keep down.

T: All right, we're in.
U: And out? How do we go out?

U: I don't like it here.
T: It won't be long.

T: Shout when they come in.
U: Now?
T: No. When they do.

U: Behind you! No. It went by.
T: Say it sooner.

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

T: I'll have to sit down soon.
U: Not here!

U: Leave them. Taln. Leave them!
T: Just these two.

T: I'm all right.
U: You went sideways since that wall. That's why we are over here.

# bark.giant
T: Go on, then. Go on!
U: It doesn't hear you.
T: It's going, look.

U: This one is too big.
T: I wanted a big one.

U: Does it know who we are?
T: I should think so.

U: It's as big as I was. No. It's as big as my one side was, that side with stones, where nobody went.
T: Well, mind your head.

T: You've got to say it to them twice, that's what I've found. The first time they just look at you.

# bark.crowd
U: Again! Do it again!
T: Hang on, I've got one stuck on my foot.

T: Did I get them?
U: I think so. Nobody stands up.

U: You landed on all of them!
T: Most of them.

U: You could tell me first!
T: I did. I said hang on.

T: What did I land on?
U: Big one. There were little ones under him.

T: I felt that in my teeth. I came down and there was one lot of them, and then there was sort of nobody, just a lot of feet.
U: I bit my tongue.

# knack.twice
T: Did I miss it?
U: No, you hit it.
T: It's still there, though.

U: Don't lean on that.
T: I'm not going to lean on it. I'm going to jump on it.

# knack.ahead
U: Who was that at back?
T: Where?
U: At back. He's gone now.

T: Did I hit all of those?
U: You didn't touch them.

T: I can't stop any shorter than that.
U: I didn't say anything.

# knack.clouds
U: Wait till that's gone.
T: How long?
U: I don't know. Count ten.

T: They walk right into it.

# knack.gaze
U: In eye!
T: I know it was the eye.

T: What's wrong with the others?
U: They stood next to him.

U: That one on left isn't sick.
T: Give it a minute.

# knack.returns
U: It's coming back.
T: What is?
U: Wall!

T: Where did I put that wall?
U: It's behind you.

# knack.rubble
T: There goes the left end.
U: It fell on two of them.
T: Two?

T: That was a good stone.
U: I'll find you another one.

# knack.last
T: Who was that?
U: One with bad shield.

U: Another one down.
T: I saw it.
U: He got two, before.

# knack.sick
U: Wash your hands.
T: With what?

T: That lot look green.
U: They always look like that.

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
T: {n} what?
U: Of them. Under you, when you land.
T: I've had {best}.
U: {best} isn't {n}.

U: {n}. One landing.
T: Where am I supposed to find {n} standing together?
U: Not my problem. Bet's on.

T: How many was that, {last}?
U: Some rolled. I don't count ones that roll.
T: They all roll.
U: Then get {n} that don't. Stone says you can't.

T: What if I get one short, does that count? If there's one that's nearly under it, his leg or something?
U: Whole ones. {n} of them.

# bet.fast
U: Could you come down harder?
T: Harder than that?
U: That was nothing, that was getting out of bed. I'll bet you stone you can't.

T: What are you humming for?
U: I hum when it's slow.
T: It wasn't slow.
U: I got through whole song. Go faster.

T: That one hurt my knees.
U: And it wasn't even fast. I bet you stone you don't get any faster.
T: All right.

U: I had goat that fell off me once, and he was quicker than you, and he wasn't even trying. I bet you stone.

# bet.air
T: What are you counting?
U: How long you're up. That was {last}.
T: Is that good?
U: No. Do {n}.

U: Birds, how long do they stay up?
T: All day, some of them.
U: I'll give you {n} seconds.

U: Stay up there longer, it's better air.
T: How long?
U: {n} seconds. You won't, you always come down.

U: You go up and I think, now we have some peace, and then we're down again. {n} seconds. I bet you can't.
T: I'll see what I can do.

# bet.sick
U: {n} of them in one go. With that sick stuff.
T: You hate the sick stuff.
U: It gets in pot. So do it once, properly, and put it away.

U: Was that {last}?
T: I didn't count.
U: I think {last}. I bet you can't do {n}, though. With sick ones, when they go off.

U: How many went off, all together?
T: {last}, I think.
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
U: Your stone boys. They never stand still long enough.
T: For what?
U: For big one. I say you don't get big one up.

U: Can they still do big one? All of them in one?
T: If they're close enough together, yes.
U: I haven't seen it in long time. I don't think they can.

# bet.elite
U: There's another big one coming, there's always another.
T: Probably.
U: You get {n} seconds for it. Then I want stone.

T: What was wrong with how I did the last one?
U: Took whole afternoon.
T: It was {last} seconds.
U: {n}, next time.

U: How long did that one take you, that big one?
T: {last} seconds.
U: Next one, {n} seconds. I'm sitting here with nothing to do, you know.

# bet.clean
U: Something hit pot again.
T: Sorry.
U: {n} seconds in there without me getting knocked. Bet you can't.

U: Go in there, in middle of them, and come out without anything hitting you.
T: For how long?
U: {n} seconds. I'd be surprised.

U: They hit you, you go sideways, I hit wall. They hit you, you go other way, I hit other wall. {n} seconds without, I want to see that.

# bet.done
T: Well?
U: I saw, I saw.

U: Luck.

T: That was {hits}.
U: One was down already.
T: Toa'uma.
U: All right, all right.

T: There.
U: I saw.

U: I wasn't looking. Did you do it?
T: You were looking.
U: I was.

T: Go on, then.
U: Not yet, they're too far.

U: You did it. All right. I'll shout.

U: You were lucky there.
T: You said you'd shout.
U: When they're closer.

U: Fine. Fine. Wait till there's more of them.

U: That last one I give you because I'm nice. He was standing next to it.
T: He was under it.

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
U: That's stone.
T: I know.
U: Nice one. Not flat one.

U: Time. Stone.
T: Already?

U: I get stone. That one, by your foot. No, other foot.

T: Does it have to be one from here?
U: Where else would you get one?
T: I don't know. I just asked.

U: Time's gone. That one there, that's stone I want.
T: That's half a wall.
U: Small piece of it, then.

T: How many have you got in there now?
U: {pot}.
T: It feels like more.

U: You forgot about bet.
T: I was busy.
U: I wasn't. Stone.

U: Put it on top. Last one's poking me.

T: Do I have to bend down for it now?
U: Do it later. I'll remember.

T: I nearly had it. I had it, and then that one got up again.
U: He was never down. Stone.

# was.down
T: What did I miss, when I was down?
U: Some went in. Small ones.

U: You keep falling down. What is wrong with you?
T: They keep hitting me.

U: You were lying there and I said get up, and then I said it louder, and then I sang bit, and then one of them stood on pot.
T: I didn't hear any singing.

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
U: Spit, then.
T: I have been.

U: They throw stones when you stop. Don't stop.
T: I have to stop sometimes, to get my breath.

U: I counted eleven stones, and two were for pot, so nine for you.
T: It was more than nine.

# was.they
U: You had your back to them.
T: They were all round me. I had my back to somebody whatever I did.

T: You get one off your leg and there's one on your arm, and by the time you've done the arm it's the leg again.

# was.clean
U: Nobody touched you. I looked.
T: One of them got the strap, here.
U: Strap is all right.

T: I'm not even tired.
U: Good. Carry me on other side for bit. This side is worn.

U: Not one! Not even small one! I was going to say it when we were in there, but then I thought, no, I say it and it goes wrong.
T: Good.

# was.close
U: I don't want to do it like that again.
T: No. Nor me.

T: That was close, wasn't it?
U: Too close. I said they were in there. I said it twice.

T: How much was left in the Well, at the end?
U: Bit at bottom. You could see stones through it.

T: I could see it going down, and I was right over by the big rocks, and I just thought, well, run, then.

# was.whole
T: I might have a wash in that.
U: In Well?
T: Just my feet.

U: Look at Well. It's full up to edge.
T: Don't lean out.

T: I kept looking round to see how it was doing, and it was always the same, and after a bit I thought I must be looking at it wrong.
U: No. It was full.

# was.one_side
T: They didn't get near it today.
U: No. They came all on one side, that helps.

U: All of them on one side, whole time, like somebody told them. On other side I could have had sleep.

# was.crowd
U: That was {n} at one time. What did you do?
T: I just came down on them.
U: Do that again.

T: I was going for the two at the front. The rest of them just happened to be standing there.
U: {n}!

# was.meteor
U: I don't like it when you go up so high.
T: You were a hill.
U: Yes. I was on ground.

T: I came down on my bad ankle.
U: Which is bad one?
T: The left.

U: When you go up I look out of hole and I see your foot, and then I see all of it, whole place, very small, and then I don't look.
T: I look at where I'm going to land.

# was.plague
T: My hands are all sticky.
U: Wipe them somewhere else.

U: You've got some of that on your neck.
T: Where?
U: Other side. Lower. Now it's on your hand.

U: Some of them were walking about sick whole time, and you didn't do anything.
T: You leave those. They give it to the others.

T: It's got in my sleeve, it's got in my other sleeve, and now I've touched my face.

# was.earth
U: You made so many walls, I couldn't see anything.
T: You could hear, though.

T: I've got stone dust in my eyes.
U: You put your face in it.

T: That last wall came up crooked.
U: Ground's crooked there. Put it further back.

U: You make so many walls now, and you still stand in front of them and not behind.
T: I like to see what's coming.

# was.summon
U: Are they always so quiet?
T: Who?
U: Those men of yours.

U: Your men stand in my way. I can't see what's coming.
T: I'll put them over on the left.
U: I'm on left.

T: One of my men had a hat on. Did you see?
U: No.
T: It might have been his head.

T: I said thanks to one of them. I know they don't hear it, but he'd come all that way with his arm off.

# was.near
U: We should go to big one sooner. It walks slow at start.
T: I wanted the small ones out of the way first.

U: You could hear big one walking. Why didn't you go?
T: I was busy here.
U: It was very loud.

U: It was from here to that stone. Not that stone, that one, small one. That's how near it was.
T: I know, I was under it.

# was.stones
U: If you come at them from side, you slide off, and it doesn't hurt.
T: I'm usually going too fast to pick.

T: It looked flat from up there. It's got a sort of lip on it, and that's what I came down on, with this hip.

# was.under
T: I've got something in my ear from down there.
U: It's water.
T: It's moving about.

T: I hit my head on one of those roots.
U: Which one?
T: There's a lot of them.

T: You forget how cold it is down there, and then you come up and you've got to hit something, and you can't feel your hands.

# was.long
T: I need to sit down for a bit.
U: Not there. It's wet.

U: Are you walking like that because of foot?
T: I'm walking like this because it's late.

U: What was first thing we did here?
T: The small ones, over by the wall.
U: No. That was other day.

T: My eyes hurt.
U: Shut them.
T: I'll fall asleep.

U: When we started I was thinking about something, and I thought it all way to end, and then from start again, and you were still at it.
T: What was it?
U: My north side.

# was.quick
U: Already? I was going to sleep for this one.
T: You can still sleep.

T: Well, that was easy.
U: Don't say that. You said that last time.

U: You're sure that was all of them?
T: I think so. I'll have a look round.

T: I'd got myself all ready for that, strap and everything, and then it was over. I don't know what to do with myself now.

# was.total
T: How many's that now, do you know?
U: {n}, about. I missed some at start.

U: That's {n}. I counted some of them twice, maybe, you were jumping.
T: It's near enough.

U: Do you know how many you've broken now? {n}.
T: Is that with yesterday?
U: With yesterday, and before.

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
T: He carries them right in, though.
U: He's slow.

T: You can't look at two of them. I tried it, I looked at one and then I looked at the other one, and then I was on my back.

# was.fort
U: Look up sometimes. They were throwing at you from up there, and you were looking at your feet.
T: All right. I'll look up.

U: You hit it and it dropped piece on you, and you hit it and it dropped piece on you, and I said, Taln, stand somewhere else.
T: It's the only place you can reach it from.

# was.elites
U: Who sends those big ones?
T: I don't know. They were here before.

T: They never say anything. You'd think one of those big ones would, they've got the face for it.

# bet.pot
T: What do you do with them all?
U: Sit on them.
T: You don't sit.
U: Lie on them, then.

T: The strap's cutting into me.
U: It's seven stones.
T: Can some of them go?
U: Which ones? That's from gates. That's from dark place. No.

U: When I shout now, does it go further?
T: Bit further.
U: It's stones. Tell me when it reaches wall.

U: There was slope, on this side. Sheep went up it.
T: Did you mind?
U: One I minded. Every morning, same one, same place.

# roots.fort
U: It goes all way down, that.
T: Don't look, then.
U: You're one who tips pot!

U: I had roots.
T: You had trees.
U: They were my trees!

# roots.falls
T: One of them's come off.
U: Where did it go?
T: Down.

# roots.well
U: That's Well, there, with strings on.
T: I can see it.
U: You were going other way!

# roots.five
U: How many has it got left?
T: Four. No, there's one round the back. Five.

# left.wall
T: I put that too far over last time.
U: I said this. Last time I said it.
T: Did you?

U: Somebody was at your wall.
T: They've had all the good stones off it.

U: You leave your walls everywhere.
T: Where am I supposed to leave them?

U: This is that wall you made when you had stone in your boot, and you said you'd take it out after, and we went home with it.
T: It's still in there, I think.

T: They've been all round it. Look at the ground. They must've stood here and had a look at it, the whole lot of them, and then gone round.

# left.wall_far
T: Somebody's built a wall here.
U: You did.
T: No, I'd have gone further over.

T: Whose is this?
U: Yours!
T: They've got the bottom course right, anyway.

U: There is your wall.
T: What wall?
U: That. In front of you.

T: Is this all right to stand behind?
U: You built it.
T: I'm asking you is it all right.

U: Your wall is falling down.
T: Which one's mine?
U: Short one, there.

T: I don't remember it being this short. I had to stand on my toes, didn't I, or was that the one with the steps?
U: You were on your knees. Then it looks tall.

# left.cairn
T: There's my heap, look.
U: Something sat on it.

U: One has come off top.
T: I'll see to it later.

T: I could use that.
U: For what?
T: To come down on.

U: Your stones are here still. I thought they take them.
T: What would they want with them?

U: I counted them when you made it, and there's one too many now, and I don't like that.

# left.cairn_far
T: Is there somebody under that?
U: No. You put it there to jump on.
T: Did I?

T: Are we allowed on that?
U: It's yours! Go on.

T: You see a heap like that and you think, well, somebody took a lot of trouble over that, and then you think, who's got the time?
U: You had time. It was before lunch.

# left.soldier
T: How long have they been like that?
U: Since you went.

T: Were they facing that way before?
U: I don't know.

T: I thought there were more of them.
U: There were more.

U: I think one of them is asleep.
T: They don't sleep.

T: Up you get, come on.
U: You have to go nearer.

T: I told them stay there, and they've stayed there, and now I feel bad about it.
U: One has moss.

# left.soldier_far
T: There's some people over there on their knees.
U: They're your soldiers.
T: What are they doing down there?

T: There's men sitting over there.
U: Then go and get them.
T: They're not mine.
U: They are yours!

T: Don't go too near. They could be anybody's.
U: They're ours!

T: Do we know those people?
U: Yes, yes. They were here last time.

U: I shout at them all time we come down this road, hello, hello, and not one looks, and I thought they're angry, and then I see it's yours.
T: They don't look round for me either.

# left.bush
U: It's same place where you were lying.
T: I don't want to hear about it.

U: What did you do, plant it?
T: I didn't do anything. I was on my back.

T: That's got bigger.
U: It was not there at all before.

U: Come away from that.
T: I'm nowhere near it.

U: You bled on it and it came up, so don't sit on anything else here, I don't want whole garden.
T: I wasn't sitting. I'd been knocked over.

# left.bush_far
T: What's that growing there?
U: That's where you went down.
T: Is it?

T: Can you eat those?
U: No!
T: I was only asking.

T: Something's come up over there by the road, a green thing. I wouldn't have said you could get anything to grow here. You'd want to dig it over first.

# left.heap
U: That's its head!
T: Don't shout. Is it moving?
U: No. It's only head.

T: Nobody's cleared that up.
U: Who should clear it up?

T: I thought it was bigger.
U: It was standing up.

T: Can we get over the top of that?
U: Not with me on your back.

U: You said they come for this one.
T: I never said that.
U: You stood there and said it.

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
U: Go round.

U: There's more of them than last time.
T: Did we do that?

U: You put one here and one there and one by bend, and now it's like walking through somebody's kitchen.
T: I'll go round.

# left.heap_far
T: Where did they get all this stone from?
U: That was walking around, all that. You hit it.

T: What did that?
U: You did.
T: What, that?

T: Somebody had a job with that one.
U: Three days you say your back hurts from it.

T: Was there always a rock there?
U: No.

# land.stones
U: That big one, somebody turned it over, or it fell off something, I don't know, but it should be other way up and I don't like to look at it.

T: You could get forty men behind that.
U: You don't have forty men.

T: There's a road on it, look.
U: That's crack.
T: It goes straight.

T: It's upside down, all of it. You could fall off that and you'd fall up. No, you wouldn't. I don't know what you'd do.

# land.view
T: How many of those is it?
U: Nine.
T: I got eight.
U: One is behind other one.

T: I don't want to fight under those.
U: Fortress is on this side.
T: Good.

T: That third one's got a chip out of it.
U: You did that?
T: I've never been over there.

U: If one of those falls it falls on next one, and then that one falls, and I don't know if they stop before they come to us.
T: They've not gone yet.

# land.gates
T: What's it a door to?
U: Nothing. I can see out other side.

T: They've built it too big.
U: For who?
T: For anybody. You'd never get it shut.

T: Can they get at us through there?
U: No, there's drop behind.

U: Last one is so small!
T: It's only further off.
U: No. It's small.

T: It'd take you a day to walk through that, and there'd be somebody at the other end wanting to know what you'd got in the bag.

# land.field
T: It's the wind.
U: What wind? There's no wind here, there wasn't any since we came. It moved by itself, and you looked at your foot.

T: There's three spokes out of that.
U: Two. That one is only bent.

U: I look at it, it stands. I look at you, I look at it again, and I think it was more to left.
T: It's a wheel, it's stuck in the ground.

# land.two
U: Who sewed this mountain?
T: Nobody sewed it. It's, I don't know what that is. It's come apart, and it's been like that.

U: There is mountain like that at home.
T: In two halves?
U: No, whole. But same color.

T: My uncle did a pair of trousers like that once. You could see which side he'd started on.

# land.descent
T: It's just lights.
U: You said that about town with bells also, and then we had to go back down all those stairs and say sorry.

T: Is that where we came down?
U: No, that was other side. It had rope.
T: It didn't have a rope.

U: Somebody up there has table and chair, and he looks down here, and he sees one man with pot.
T: And a lot of the others.

# land.three
U: One is missing.
T: Where?
U: Left side. Third. No. Now I don't find him.

U: Do I say hello?
T: To stones?

T: Who stood them up?
U: Maybe they stood up alone.
T: Could you do that?
U: I used to.

T: I got as far as counting their hats, and then one of them hadn't got one, and I had to start again from the other end.
U: They have no hats. It's snow.

# land.stair
T: That top one's coming off.
U: Let it.

U: First step is broken.
T: Everybody treads on the first one.

T: If you were up on top of that, could you see the Well?
U: I can see it from here.

T: Whoever did that was all right for the first few, and then I think he had to go somewhere, and he let the boy finish it.

# land.count
T: You couldn't reach that with a ladder.
U: You could stand on something.

U: Did you make those when I slept?
T: You don't sleep.
U: I do, little bit.

T: They've got the last one crooked.
U: So is yours.

U: So it's four, and one across, and four, and one across, and somebody stood there and did that, and where did he stand?
T: He'd have had a rope.

# light.out
T: Did you see that one go out?
U: Which?

U: It's darker up there.
T: On the left, yes.
U: Your left or my left?

T: Was that us?
U: Was what us?
T: That light. It went when the big one came down.
U: Maybe.

U: Another one is out!
T: Don't shout, I can see it.

U: I told you it would go out.
T: You said no such thing.

T: It's got darker over there, or it's my eyes.
U: No, one is out.

U: They should bring new one.
T: It's a long way up with a light.

T: Which one was it that went?
U: Third, from this side.
T: That was the good one.

T: I was looking right at it, and I turned round because you said something, and when I looked back it'd gone. What was it you said?
U: Nothing. I asked what's for eating.

U: Before it was dark one, light one, light one, dark one, and I had song for it, and now it doesn't go with song.

# light.back
U: That one was dark last time.
T: Which?
U: Second from end.
T: Which end?

T: Somebody's been up there.
U: Or it did it alone.

U: One more is burning.
T: I know. I saw.

T: Is that one new?
U: No. That one you put out.
T: Did I do it wrong?

T: I could've sworn we'd done that one. I remember doing it because that was when I had the cramp.
U: It's burning. You can have cramp again.

# light.last
T: That's all of them out.
U: Good.
T: I can't see a thing up there now.

T: That was the last one.
U: Are you sure? There's small one on right.
T: That's not a light.

T: Nine, I make it.
U: Nine.
T: You counted as well?

U: Now there's nothing up there. I looked at them so long, and I had one I liked, and it's gone also.
T: Which one did you like?
U: Fat one.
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
