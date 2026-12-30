class_name KitTalkText
extends RefCounted
## Everything Taln and Toa'uma say on the four-kit run (P2-54, spec v1.69), in
## one place. BOOK is plain text: "# name" begins a talk or a pool, an empty
## line ends a piece, "T:" is Taln, "U:" is Toa'uma, and "O:" is whoever speaks
## with Toa'uma's voice when it isn't him. Change a line here and it is changed
## in the game.
##
## A talk (TOPICS) is told piece by piece, in this order, over many runs. A pool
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
## he was last here (KitLandmark).
##
## Taln is plain and never resents the nine. Toa'uma leaves out his articles.
## Nobody says he wins, and nobody says that somebody will come.

const TALN := &"taln"
const TOAUMA := &"toauma"
const OTHER := &"other"
const LETTERS: Dictionary[String, StringName] = {"T:": TALN, "U:": TOAUMA, "O:": OTHER}

## The talks, in the order they come up.
##   from: stations he has Held by then.   at: told there first.
##   tells, word: who asks where he was when they go on, and what the other says.
##   memory, kit: he can give it up once it is told, and that kit gets it.
##   past: told back on Roshar (P2-57) and nowhere else.
const TOPICS: Dictionary[StringName, Dictionary] = {
	&"horse": {"from": 0, "at": &"shelf", "tells": TALN, "word": "Horse.", "memory": "The gray horse", "kit": &"meteor"},
	&"left": {"from": 0},
	&"roof": {"from": 0, "tells": TALN, "word": "Roof.", "memory": "The roofs", "kit": &"meteor"},
	&"pot": {"from": 1, "at": &"watch", "tells": TALN, "word": "Your grandmother."},
	&"sword": {"from": 1, "at": &"gates", "tells": TALN, "word": "Sword.", "memory": "Kalak's sword", "kit": &"earth"},
	&"cousin": {"from": 1, "tells": TOAUMA, "word": "Your cousin."},
	&"bread": {"from": 1, "tells": TALN, "word": "Bread.", "memory": "Ash's bread", "kit": &"plague"},
	&"count": {"from": 2, "tells": TALN, "word": "Wall."},
	&"guess": {"from": 2},
	&"recruits": {"from": 3, "at": &"quiet_field", "tells": TALN, "word": "Soldiers.", "memory": "The first thirty-six", "kit": &"summon"},
	&"nale": {"from": 3, "tells": TALN, "word": "Nale.", "memory": "Nale and the hay", "kit": &"earth"},
	&"boots": {"from": 3, "tells": TALN, "word": "Boots.", "memory": "The boots", "kit": &"summon"},
	&"song": {"from": 4, "memory": "His grandmother's song", "kit": &"plague"},
	&"rain": {"from": 4, "tells": TALN, "word": "Rain.", "memory": "Jezrien in the rain", "kit": &"summon"},
	&"woman": {"from": 4},
	&"tooth": {"from": 5},
	&"oath": {"from": 5, "tells": TALN, "word": "Your oath.", "memory": "The oath", "kit": &"earth"},
	&"body": {"from": 6},
	&"nine": {"from": 6},
	&"name": {"from": 7, "memory": "His name", "kit": &"all"},
	&"eleven": {"at": &"eleven", "past": true, "tells": TALN, "word": "Crab."},
	&"night": {"at": &"night", "past": true, "tells": TALN, "word": "Ones with your face."},
	&"ferry": {"at": &"ferry", "past": true, "tells": TALN, "word": "Boat."},
	&"pass": {"at": &"pass", "past": true, "tells": TALN, "word": "Auntie."},
	&"lake": {"at": &"lake", "past": true, "tells": TALN, "word": "Fish."},
}
## Said by whoever tells it, before he goes on.
const WHERE_WAS_I := "Where was I?"

## Told again, a pool gives another piece each time; a talk is told once.
const BOOK := """
# horse
T: I had to give my spear in, and they put me on the horses.
U: On them?
T: To look after them. Me and two boys, and the boys were no use.

T: She'd come back without her man, this gray mare, and they were short of somebody to do the horses.
U: So she was yours.
T: No, no, she was the company's.

U: What was her name?
T: I never knew. He was the only one who knew it. I called her all sorts of things.

U: This is one who bites.
T: Yes. She had the end off Orrin's finger. He cried, and then he went round and showed everybody.

T: I did her feet myself because nobody else would go in with her. You had to keep your shoulder up against her the whole time, so she couldn't get her head round.
U: And you she did not bite.
T: Oh, she bit me. I'm only telling you how it was done.

T: They wanted all the horses, up by the river, and I told them she was lame.
U: Did they believe you?
T: No. The man had her out and walked her up and down.

U: So where is she now, horse?
T: Somebody had her. There was a new man in the yard and he didn't know one from another.

# nale
U: Who was it who picked you?
T: Nale.
U: Is that one with horses?
T: No, that was me. He did the law.

T: He told me I'd got the hay in the wrong place.
U: Did you have it in wrong place?
T: No! The roof leaked on the other side, that's why it was there.

T: The next morning he was back about the hay again. He wanted to know had I thought of putting it up on something.
U: And had you?
T: There wasn't any wood.

T: So about a month after that he says, there's to be ten of us, and we've got nine, and I've told them you. I said, told them me for what?

T: So I went round there that night and got him up.
U: Was he angry?
T: No, he made me sit down and have something to eat. I was the angry one.

T: Two days we were at it. Somebody kept bringing food in and taking it away again.
U: Over this?
T: Over that, and then it was about whether you can hang a man for a cow. I forget how we got on to that.

T: I said to him, what if I don't? And he said, then we'll have to ask somebody else.
U: Who?
T: He didn't know. Some fellow. That's what I couldn't get past.

# pot
U: What is in there, that you feed?
T: It's a sort of starter. Like you'd have for bread, only you don't bake it. My grandmother brought it over with her.

T: They could only take what they'd got on. So she had two dresses on and this tied round her here, and she told the man at the gate she was expecting.
U: How old was she?
T: Sixty. Sixty-odd. I suppose he didn't like to say anything.

T: My mother couldn't stand it. She said it was like living with a goat.
U: It smells like goat.
T: It doesn't. It smells a bit when it's hungry.

T: It got in the well once, when I was six or so. Our whole side of the village was sick for a week. She made me swear not to tell anyone.
U: You are telling me.
T: Yes, well. That's a long time ago now.

T: You never give it meat, that was the main thing. She was very strict about that.
U: What do you give it here?
T: Well, there's only the one thing here, isn't there?

# woman
U: She had you by arm. Do you remember this?
T: Who did?
U: She who brought me! She was holding you up by arm, and I was in other hand, in some cloth.

T: She told me you'd talk and I wasn't to be frightened. Then you shouted something and I dropped you.
U: I was asleep! Somebody opens your door in middle of night, you would shout also.

T: You didn't talk at all for the first few days.
U: I talked! You were on floor with your hands on your ears.

U: What did she look like to you?
T: I couldn't see her face. The light was behind her.
U: No, that was her.

U: She did ask me. I want you to know this. She asked and I said yes.
T: Yes to what, though?
U: I thought it was for one season. My cousin did one season for some people in hills and they gave him valley.

T: Did she ever say why she'd come to me?
U: You were one who was here.
T: Yes, but there must've been others she could have asked.
U: Where?

# recruits
T: The first lot I ever had was thirty-six. Somebody'd given me a list, but he'd written it down how it sounded, so they were all wrong.

T: I'd say, feet, and they'd all look down at their feet. Every time. Don't look at them, I'd say, just move them!

T: I had one who couldn't march, Dob. He'd go off on the wrong foot and then the whole row was wrong.
U: Put him in front.
T: In front! Then they'd all have been wrong.

T: There were two brothers I couldn't tell apart, so I had one of them shave his head.
U: This is good idea.
T: The other one did his that night. They thought it was very funny. I had to have them in different rows.

T: Harran was the quick one. He'd take the others through it again after I'd gone off.
U: You let him?
T: I told him to stop, and then they got worse, so I had to tell him to go on with it.

U: You had them whole summer?
T: No, no. Nine days, I think it was. Nine or ten.

U: And how many came home?
T: Eleven. Dob did.
U: And quick one?
T: Harran? No. I went to see his father. I kept calling him Dannel, and it was his brother who was Dannel, and he didn't say.

# cousin
U: My cousin is cliff. I told you this already.
T: That's the one who got married?
U: No, no. That is other cousin. This one is by sea.

U: People come all day to look at him. They bring lunch and sit on him. He complains, he complains, and then it rains one day and nobody comes, and you should hear him then.

T: So where were you, from there?
U: You go past him and it is two days more. There is river, and then some goats.
T: And then you?
U: Then other goats, and then me.

U: At wedding he would not speak to me. All because I said to her family he is crumbling.
T: Was he?
U: On one side, yes! Everybody could see it!

T: Did you two ever make it up?
U: I sent somebody to him with message.
T: And?
U: And then I came here. It's long way for him to come and tell me.

U: He is probably in sea by now.
T: You don't know that.
U: He was leaning when I left! It is just sand under him.

U: When you get out you can go and look at him.
T: At who?
U: At my cousin!
T: Where was it again?

# bread
T: Ash did the cooking for a bit, when the cook was ill. We'd all said we'd take turns, and then somehow it was just her.

T: She did a loaf. She'd put it right down in the coals and it was black.
U: Inside it's also black?
T: No, inside it wasn't done.

T: Nale had some more. Jezrien said he'd eaten earlier on.
U: And did he?
T: No, he'd been with us since the morning.

T: Chana wouldn't touch it. She said she'd rather go without, and Ash heard her.
U: And then?
T: And then we didn't have any bread for a week.

T: She was good at drawing, though. She did all of us one night, round the fire. She gave me an enormous head.
U: It is big.
T: Is it?

# sword
U: Didn't you have good sword before?
T: I've had lots.
U: From Kalak.
T: Oh, that one.

U: And where is it now?
T: It's in a river.
U: What river?
T: I don't know what they call it now. It's by where the old ferry was.

T: He kept asking to see it. He wanted to look at the edge.
U: And what did you say?
T: I said I'd left it with the horses.

T: I told him in the end it'd been stolen.
U: Who stole it?
T: I said I didn't know who. Then he wanted to go round all the tents and look for it.

T: He put a lock on my door after that. He came round himself with his tools and did it, and I had to stand there and hold things.

U: You should have told him.
T: He knew. Chana was with me at the river, she'd told him that same week. I only found out years after.

# count
T: I used to scratch one in every time they stood me up again. On the wall, about here.
U: What with?
T: A stone. I had a nail for a while.

U: And then you lost your place.
T: I couldn't find the wall. I knew it was on the left as you came up from the water, and there wasn't anything on the left.
U: So you stopped?
T: No, I started another one.

U: I know how many it is.
T: Don't tell me.
U: I don't tell you. I only say that I know it.

T: Is it more than a thousand?
U: You said don't tell you.
T: I know I did. Is it, though?

T: Start from the Shelf. Call that one.
U: Why there? There were many before.
T: I wasn't doing anything before, I was only getting hit. Start from there.

# nine
U: You talk like they went to get water.
T: Well, how do you want me to talk?

T: Vedel wanted to build a house. She'd picked the place and everything.
U: Where?
T: Somewhere by the sea, I think. She showed me on a map.

U: Me, I would be angry.
T: I know you would. You're still going on about that wedding.
U: Because he was wrong about wedding!

T: Pailiah had a cough. I never heard if that cleared up.

T: Do you think they're all right?
U: Who?
T: The others.
U: They are better than you.

# oath
U: What did you say to him?
T: Who?
U: To him! When you took it.
T: I said all right.

T: My grandmother wouldn't have his name in the house. There was nothing left where she came from, she said there wasn't a tree. And he was meant to be looking after it.

U: And you said yes.
T: Not straight off. I said I had to see to the horses. I did all forty of them, I did their feet and everything, and he was still there when I came out.

# roof
U: Where did you learn this, to jump at people?
T: I used to go up on the roofs. I was nine or ten. My mother hated it.

T: I came down on my feet, that was the funny thing. There was an old man going past and he clapped.
U: So you did it again.
T: I was up there all afternoon. Then I broke this wrist, and my mother came out.

U: Whose hat was it?
T: What hat?
U: On roof! You went up for hat.
T: Oh. My uncle's. I don't think he ever got it back, now you say it.

U: What do you do when you jump and there's nobody there?
T: I land.
U: I mean do you feel stupid.
T: A bit, yes.

# left
U: When I say left, which left do you think I say?
T: Yours. You're on my back, so you're looking the other way.
U: I turn it round for you! Before I say it I turn it round!
T: Well, so do I.

T: Is that what you've been doing all this time?
U: From first day.
T: I thought you were just wrong.

T: You say left and I'll take it as my left.
U: That is what you do now!
T: Is it?

# song
U: No, it goes down there.
T: What does?
U: Your song, in middle. You went up.
T: It's always gone up.

T: How did it go, then, when it went down?
U: I don't sing.
T: Just hum it. Just that bit.
U: No. You will laugh.

T: There's another verse but I don't think it's for children.
U: I'm not child.
T: No, I know. I've only got half of it anyway.

# rain
T: It ought to be raining at home.
U: In what month?
T: What month is it?

T: Jezrien and I got caught in it once, out on the flat, no cover anywhere. We just ran. He'd got long legs, but he had all that gear on.
U: Who was first?
T: Chana had to come out and find us. We'd gone right past the camp.

U: It was good for me, rain. After, I was clean, and all little plants came out on me.
T: Did it tickle?
U: You get used to it. I would not mind it now.

T: Do you think it's rained up there at all?
U: On me? It rains every day in summer. Two hours, and then it stops.

# tooth
T: Feel that.
U: Feel what?
T: That tooth, it's back. It's the same one.

U: Leave it alone.
T: I'm not doing anything.
U: You push it with tongue. I can hear it.

T: I might have it out again.
U: With what?
T: I don't know, string. A door.
U: Find me door here.

# boots
T: I owed a man for a pair of boots. I'd told him I'd be back at the end of the week.
U: How much?
T: Four. No, it was five, he'd done the heels.

U: He is not waiting for it.
T: I know he isn't. It's just I said the end of the week.

T: They were good boots, too.
U: What happened to them?
T: Jezrien borrowed them and he never brought them back. Well, he may have. I wasn't there.

# guess
U: I am thinking of something. Ask me.
T: Is it a rock?
U: Ask properly! You have to ask is it big, is it small.
T: Is it big?
U: It's very big.
T: It's a rock.

T: All right, I've got one.
U: Is it person?
T: Yes.
U: Is it Nale?
T: No.
U: It's always Nale with you.

U: Ask me again.
T: Is it a rock?
U: No.
T: Is it your cousin?
U: You looked!

# body
U: I was big. I could sit down in valley and see over both sides.
T: Which valley?
U: You don't know it. It was mine.

T: How tall were you?
U: Who measures this?
T: Well, next to that wall, say.
U: Which wall?
T: That one.
U: Oh, much more.

U: In here I can't put my leg out.
T: You haven't got a leg.
U: That's what I say! I can't put it out!

T: Does it hurt, being in there?
U: It's small. It is like, I don't know. You were ever in barrel?
T: Once, yes.
U: Why were you in barrel?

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

# after.nale
T: Who was it put my name down for this?
U: Nale.
T: I don't think I ever spoke to him.

U: You and Nale had argument about hay.
T: Did we? I thought he did the law.

# after.song
T: What's that you're singing?
U: It's your grandmother's. You sang it here.
T: It's nice. Is there any more of it?

U: You used to sing.
T: What, me?
U: Every time you fed pot.

# after.recruits
U: That one walks like Dob.
T: Who's Dob?
U: He was at back. He couldn't march.

# after.bread
U: Ash made bread for all of you, and it was black.
T: Was it burnt?
U: Yes, it was burnt! That's what I am telling you!

T: Ash, was that the tall one?
U: That was Nale.

# after.sword
U: Somebody made you sword, and you lost it.
T: That's not like me.
U: And then you told him it was stolen.
T: Did he believe me?

T: Kalak never gave me anything, did he?
U: He gave you sword and lock.
T: What did I want with a lock?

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

# after.rain
U: You ran in rain with Jezrien, and Chana had to come for you.
T: Jezrien ran?

T: Is that rain?
U: No. That's them, they come up road.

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

# after.oath
U: You did horses first, and then you said yes.
T: Yes to what?

T: Whose idea was all this?
U: You ask me? I came later.

# after.boots
T: I think I owe somebody some money.
U: Five. For boots.
T: I haven't got any boots.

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
T: Then I'll come back.

U: I hear them.
T: Already?
U: They were here before you.

U: I want to be in front this time.
T: You can't be in front, I've got to see where I'm going.

U: Go slow this time.
T: I did go slow.
U: You ran!

U: Who is that, by stone?
T: Where?
U: No, he's gone now.

T: Have we got time to eat something?
U: No.

# more.fortress
T: Mind, there's bits still coming down.
U: On you. I'm in pot.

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
U: Why, do you want one?

U: You can stop hitting it now.
T: Is it down?
U: It's down long time.

T: Which one was that?
U: What do you mean, which one? This one!

T: I thought it'd be harder than that.
U: You were in there since morning!

U: What did it say?
T: Who?
U: Fortress. It said something, when it went.

# more.held
T: I need to sit down.
U: There's stone behind you.
T: Is it clean?
U: Is it clean!

U: They go home.
T: They haven't got a home.
U: They go somewhere.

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
T: I'm not eating that.

T: I've got something in my shoe.
U: Stone?
T: I hope so.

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
U: You could go back with him on leg.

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

# way.watch
U: You didn't lie down.
T: When was I going to lie down?
U: There was some time, after big one.

T: What was I doing?
U: You wanted to do your strap.

T: Is it my turn?
U: For what?
T: To keep watch.
U: It's always your turn. I'm in pot.

U: You slept just now. You were standing up.
T: Did I?
U: Yes! I talked and you said nothing.

# way.shelf
U: Don't stand there.
T: I've only just got here.

U: You went through again.
T: Yes, I've got it all down my back.

T: It was all right this morning, that bit.
U: Which bit?
T: Where I'm standing.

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

# way.count
T: Is it still full, the Well?
U: How would I know? I'm here with you.

U: Is it one more or two more?
T: What?
U: Places.
T: I've not been counting.
U: You?

T: How much longer, do you think?
U: With that one? You did half. Maybe more than half.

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
T: Leave it in, then.

T: Did you say something?
U: I said they come from left.

U: Drink something.
T: There isn't anything.
U: There was some in bag.
T: I had that.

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

# way.end1
U: Is he dead, that one?
T: I think so. Stay away from it for a bit.

T: Is that all of them?
U: I don't hear anybody.
T: Well, listen again.
U: I listen. There is nobody.

# way.end2
T: Which way's the wall?
U: Go past Well, and then more.

U: You're limping.
T: I'm not.
U: Up, down, up, down. I'm in pot, I know when you limp.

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
T: You can if you want.

# back.roof
T: It was my uncle's hat.
U: I told you it was hat.
T: You said it was mine.

T: I broke this wrist, you know, coming off a roof.
U: You told me.
T: Did I? I'd forgotten I told you.

# back.sword
T: I ought to have told Kalak about that sword.
U: Now you remember it!
T: It's been in that river all this time.

T: He had me hold the screws for him.
U: What screws?
T: For the lock.

# back.bread
T: Ash was the short one.
U: I know this.
T: You told me she was the tall one.
U: I said that was Nale!

T: I could eat some of that bread now.
U: It was black!
T: I know it was.

# back.recruits
T: I've got nearly all of them now, the names. There's one I can't get.
U: Dannel?
T: No, that's the brother.

T: Dob! Dob couldn't march.
U: Yes.
T: I've been trying to think of that.

# back.nale
T: It was about the hay.
U: What was?
T: Me and Nale. He had a point, actually, about the hay.

U: Why do you smile?
T: I was thinking about Nale and that cow.
U: What cow?
T: Didn't I tell you about the cow?

# back.boots
T: Five, I owed him.
U: I know.
T: I would like to pay him, you know.

T: They pinched a bit, to start with.
U: Boots?
T: You had to wear them in.

# back.song
T: It does go down there.
U: I said!
T: No, you were right. It goes down and then it goes up.

U: Sing it, then.
T: What, now?
U: When they are gone.

# back.rain
T: It was coming down so hard you couldn't see your hand. We thought it was very funny, I don't know why.
U: Because you were wet.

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

# back.name
T: Taln.
U: What?
T: I was only saying it.

T: You can call me by it, if you like.
U: I did call you by it! All this time!
T: Did you?

# shelf.begin
T: Don't stand about where you land. It goes out from under you.
U: I know this. I was there also.

T: Which way do you want to go?
U: You ask me?
T: I went left last time and I didn't like it.

U: Move your feet!
T: I've only just come down.
U: Yes, and it is cracking, move!

# shelf.fortress
U: Fortress is down.
T: Is there anyone still in it?
U: Two. They're coming out on other side.

T: That's that one. Where's the big one got to?
U: He's at far end. He didn't move.

# shelf.held
U: I said go!
T: I did go.
U: You went left!

T: Was that the last one?
U: There's one sitting by rocks, but he isn't doing anything.
T: Leave him.

# shelf.closed
T: What got past us?
U: Ones on left. You were busy with stone, and they walked round you.

T: I jumped too early.
U: You jumped on nobody. They were not there yet.
T: That's what I said.

# watch.begin
T: There won't be a break tonight, so if you've got anything loose, do it up now.
U: Your strap is loose.
T: Which one?

T: Where did I put the pot?
U: You have it on. It's on your back, I am sitting on it.

U: You didn't sleep again.
T: I did. A bit.
U: When?
T: While you were going on about your cousin.

# watch.fortress
U: Fortress is down. Are you awake?
T: Yes.
U: Then why do you go that way?

T: Was that the last of them?
U: No, there's more on road. There is always more, it's that kind of night.

# watch.held
T: Is that the lot?
U: For now. Sit, before you fall on me.

# watch.closed
U: You stopped. I saw it, you stood there and you did nothing.
T: I was getting my breath.
U: You were asleep!

U: You went to sleep standing up.
T: I didn't, I was leaning.

# gates.begin
U: One of them is shut.
T: Which one?
U: I can't see it from here. Go closer.

T: Kalak would've put the wall further back.
U: So put it further back.
T: I haven't got the stone for it.

T: Shout when they move the gate.
U: I always shout.
T: Well, shout a bit sooner.

T: Which of them's shut?
U: Wait. I can't see past you.

U: Listen. That's gate.
T: Which one?
U: Wait, it didn't stop yet.

# gates.fortress
U: They had ladder in there. What do they want with ladder?
T: I don't know. Leave it.

T: See if the wall's still up, will you?
U: It's up. It lost some off end.

# gates.held
T: I thought that end was going to go.
U: Which end?
T: That one, where it leans.
U: It isn't leaning!

# gates.closed
U: They changed it when you had your back turned.
T: They always do.
U: So don't turn your back.

T: Which one did they come through?
U: Middle, and then all of them.
T: All of them?

# quiet_field.begin
U: I knew somebody from this hill.
T: Not one of these?
U: No, no. He was from other side of it.

T: What do you think of this stone?
U: Too soft. Try next one, by path.
T: This one?
U: Other side of path!

# quiet_field.fortress
T: How many have we got left?
U: Enough. One lost his head, but he's still walking.

T: Get them back in a line.
U: You tell them. They don't listen to me.

# quiet_field.held
T: You can tell them to stand down.
U: They don't understand me.
T: I thought you spoke the same.
U: Same! They are from other end of country!

# quiet_field.closed
T: Didn't anyone see them coming?
U: I saw them. I said behind you, and you looked, and then you went on with what you were doing.

# parting.begin
T: Careful, half of them aren't there.
U: What do you mean, not there? I see them.
T: So do I. You go up to one and there's nobody.

U: That's Kalak!
T: It isn't. Don't look at him.
U: He's waving to us.
T: I know he is. Come on.

# parting.fortress
U: That was real one. I felt it.
T: Where did the others go?
U: What others?

T: I went right through that one. He's not there.
U: That big one is there. He hit you.

# parting.held
T: Did you see some people, at the back there?
U: How many?
T: Nine.
U: No. I didn't see anybody.

# parting.closed
T: I let one walk right up to me. I thought it was Jezrien.
U: It didn't look like Jezrien.
T: Well, it was dark.

T: He waved, so I waved.
U: And then?
T: And then he hit me.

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

# descent.fortress
T: Did it come down?
U: I heard it come down. Don't go and look, there's edge there.

# descent.held
T: What's this on my hands?
U: I don't know. Wipe it on wall.

T: Is there another way up?
U: You ask this now?

# descent.closed
T: Where did they get past us?
U: On stairs. You were below, and they went over you.

# muster.begin
T: They won't last here. Get them up, and get some more up behind them.
U: How long do they have?
T: I never counted.

U: One of them asked me something.
T: What did he want?
U: I don't know, it was hill talk, I only know little bit.

# muster.fortress
T: Who's left?
U: Nobody. That tall one got as far as door.

# muster.held
T: Can we get the same ones up again, after?
U: Those? No, they're finished. We take others.

# muster.closed
T: I sent them out too far.
U: You always send them too far. You did it with last ones also.

# stair.begin
T: What do you call it, the one with the spikes?
U: What spikes?
T: They come up. Out of the ground.
U: You call it spikes.

T: Which one's this?
U: Which what?
T: This, that I've got in my hand.
U: I don't know, I can't see your hand.

# stair.fortress
T: What was that we just knocked over?
U: Fortress.
T: Fortress. That's right.

U: That was one of them. Now there's other one, up there.
T: Other what?
U: Fortress!

# stair.held
T: What's this place called?
U: It isn't called anything.
T: No, I know, but what do we call it?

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

# count.fortress
T: How many's that?
U: Today?
T: Yes, today. I don't want the other one.

# count.held
T: Have you got anything sharp?
U: What for?
T: I want to put one up.
U: There's nail. It's where you left it.

T: Where's that nail?
U: In wall, where you left it.
T: Which wall?

# count.closed
T: Put one up anyway.
U: But you didn't Hold it.
T: No, but I was here, wasn't I?

U: I thought it was still good.
T: So did I.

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
T: How many?
U: Some. Six, there's one carrying another one.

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

U: You had all that time, and now look.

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
T: It's off down the road. Come on.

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
U: It's stuck! Hit it!

T: It's got its head in the ground.
U: I see that. Hit it!

U: Look, it can't get out. Go!

U: Go behind it, quick!

U: All eyes are open! All of them!

T: How long's it going to stay like that?
U: You ask me now? Hit it!

U: Ha! Pull, pull!
T: Are you talking to that thing?

T: Is it stuck?
U: Stuck, yes! Go!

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
U: All nine. Hit!

U: Hit that one!
T: Which?
U: That one, near you!

U: It's shut! Hit it!

T: What's it got hold of?
U: Nothing! Go!

U: It caught only dirt. Ha!

U: Eyes are open! On knuckles, there!

# bark.hand_met
T: Can it let go of that?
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
T: Sit down a minute, if you want.
U: I'm sitting.

T: Is it over?
U: No. They are standing in road, talking.

T: Let me see to this strap.

U: You have something in your hair.
T: What is it?
U: Part of somebody.

U: How many was that?
T: Don't start.

U: What are you looking for?
T: I had a bit of string.

U: One is lying there and he looks at you.
T: He's all right. He can't get up.

T: My back's gone.
U: Gone where?

U: It smells here.
T: That's them.
U: No, it's you.

T: Move over, you're digging into me.
U: I'm in pot! How do I move over?

U: Do you know this song?
T: You're not singing anything.
U: In my head. Do you know it?

T: I can't get this open.
U: Use teeth.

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

# bark.nine
U: It dropped one on them!
T: Good. That side again, then.

T: How many has it got left?
U: I can't see back of it.

U: Don't stand there!
T: Where?
U: There! Where you stand!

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

U: It can't turn! Hit it!

# bark.hurt
U: Go under for while.
T: In a minute.
U: Now!

T: I'll have to sit down soon.
U: Not here!

U: Leave them. Taln. Leave them!
T: Just these two.

T: I'm all right.
U: You're not. You go sideways.

# bark.giant
T: Go on, then. Go on!
U: It doesn't hear you.
T: It's going, look.

U: It's too big.
T: Well, I wanted it big.

U: Does it know who we are?
T: I should think so.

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
U: They walk into everything.

# knack.gaze
U: In eye!
T: I know it was the eye. I was aiming at the eye.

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
T: I didn't put it behind me.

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
T: No they don't.

T: Has he been touching me?
U: Who?
T: The one with the sling. Look what he's throwing.

# left.wall
T: I put that too far over last time.
U: I said this. Last time I said it.
T: Did you?

U: Somebody was at your wall.
T: They've had all the good stones off it.

U: You leave your walls everywhere.
T: Where am I supposed to leave them?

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

# left.cairn
T: There's my heap, look.
U: Something sat on it.

U: One has come off top.
T: I'll see to it later.
U: You won't.

T: I could use that.
U: For what?
T: To come down on.

U: Your stones are here still. I thought they take them.
T: What would they want with them?

# left.cairn_far
T: Is there somebody under that?
U: No. You put it there to jump on.
T: Did I?

T: Are we allowed on that?
U: It's yours! Go on.

# left.soldier
T: How long have they been like that?
U: Since you went.

T: Were they facing that way before?
U: I don't know. I was facing this way.

T: I thought there were more of them.
U: There were more.

U: I think one of them is asleep.
T: They don't sleep.
U: Well, look at him.

T: Up you get, come on.
U: You have to go nearer.

# left.soldier_far
T: There's some people over there on their knees.
U: They're your soldiers.
T: What are they doing down there?
U: You said wait.

T: There's men sitting over there.
U: Then go and get them.
T: They're not mine.
U: They are yours!

T: Don't go too near. They could be anybody's.
U: They're ours!

T: Do we know those people?
U: Yes, yes. They were here last time.

# left.bush
U: It's same place where you were lying.
T: I don't want to hear about it.

U: What did you do, plant it?
T: I didn't do anything. I was on my back.

T: That's got bigger.
U: It was not there at all before.

U: Come away from that.
T: I'm nowhere near it.

# left.bush_far
T: What's that growing there?
U: That's where you went down.
T: Is it?

T: Can you eat those?
U: No!
T: I was only asking.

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
U: That's bottom we are looking at.
T: Is it?
U: Top has gravel on it. That has no gravel.

T: You could get forty men behind that.
U: You don't have forty men.

T: There's a road on it, look.
U: That's crack.
T: It goes straight.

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

# land.gates
T: What's it a door to?
U: Nothing. I can see out other side.

T: They've built it too big.
U: For who?
T: For anybody. You'd never get it shut.

T: Can they get at us through there?
U: No, there's drop behind.
T: You can see that from here?
U: No.

U: Last one is so small!
T: It's only further off.
U: No. It's small.

# land.field
T: What would you put on a wheel that size?
U: Is it wheel?
T: What else is it?

U: It moved.
T: It hasn't moved.
U: Little bit.

T: There's three spokes out of that.
U: Two. That one is only bent.
T: Bent's no good either.

# land.two
T: Do you think that was one mountain?
U: It's still one. It has gap.

U: What are those for, in middle?
T: To keep it together, I suppose.
U: It doesn't work.

U: There is mountain like that at home.
T: In two halves?
U: No, whole. But same color.

# land.descent
T: Are those steps?
U: For who?

U: Somebody lives up there.
T: Where?
U: With lights.
T: Nobody lives up there.

T: Is that where we came down?
U: No, that was other side. It had rope.
T: It didn't have a rope.

# land.three
U: One is missing.
T: Where?
U: Left side. Third. No. Now I don't find him.

U: Do I say hello?
T: To stones?
U: I am stone.

T: Who stood them up?
U: Maybe they stood up alone.
T: Could you do that?
U: I used to.

# land.stair
T: That top one's coming off.
U: Then good that we are down here.

U: First step is broken.
T: Everybody treads on the first one.

T: If you were up on top of that, could you see the Well?
U: I can see it from here.
T: Can you?
U: No.

# land.count
T: Who'd want them that big?
U: Somebody with bad eyes.

T: You couldn't reach that with a ladder.
U: You could stand on something.
T: On what?

U: Did you make those when I slept?
T: You don't sleep.
U: I do, little bit.

T: They've got the last one crooked.
U: So is yours.
T: Mine's straight. You're looking at it from down there.

# light.out
T: Did you see that one go out?
U: I was in pot.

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
U: I thought it.

T: It's got darker over there, or it's my eyes.
U: No, one is out.
T: Good. I thought it was my eyes.

U: They should bring new one.
T: It's a long way up with a light.

T: Which one was it that went?
U: Third, from this side.
T: That was the good one.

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

# light.last
T: That's all of them out.
U: Good.
T: I can't see a thing up there now.

T: That was the last one.
U: Are you sure? There's small one on right.
T: That's not a light.
U: What is it, then?

T: Nine, I make it.
U: Nine.
T: You counted as well?
U: There isn't much to do in pot.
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
