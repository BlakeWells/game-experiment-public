class_name ConvertTalk
extends RefCounted
## What the converts say. They sound like anybody who is scared, or a bit too calm: whole sentences, nothing twice, nothing broken. At
## most one small thing in a talk is off, and above all it is a fact: the number on their door is not the one they had. Who has looked at
## the list of residents knows better.

const KNOCKS := ["Hello? Is somebody in there?", "Please open the door. Somebody is hurt out here.", "I saw your light under the door. Can you help me?"]
const CALLS := ["Wait, please! Can I talk to you?", "Excuse me! Somebody is hurt, I need help.", "Oh, thank God, another person. Wait for me!"]

const PLEADS := ["Help! Please, somebody help me!", "Is anybody there? I hurt my leg and can't walk!", "Please, somebody! My friend isn't breathing!", "I'm hurt! I'm over here, in the hall!"]

const DOOR := {start = "asks", nodes = {
	"asks": {says = ["It's {name}, from {wrong}. A woman is hurt out here. Can you open the door?", "I'm {name}, I live in {wrong}. My friend is bleeding. Please come out and help me."], answers = [
		{"say": "Which flat did you say?", "to": "flat", "once": true},
		{"say": "Who is hurt?", "to": "who", "once": true},
		{"say": "Wait there. I'm coming out.", "to": "good", "do": "waits_outside"},
		{"say": "That's not where {name} lives.", "to": "caught", "do": "scratches", "keeps": true},
		{"say": "Go away.", "to": "away", "do": "is_sent_away"}]},
	"flat": {says = "{wrong}, right down the hall. We met in the elevator once, don't you remember?"},
	"who": {says = "My friend. She fell on the stairs and can't get up. It isn't far from here."},
	"good": {says = "Thank you. I'll wait right here at your door.", ends = true},
	"caught": {says = "...", ends = true},
	"away": {says = "All right. I'll come back later, when you're asleep.", ends = true}}}

const FACE := {start = "asks", nodes = {
	"asks": {says = ["A woman is hurt and needs help. Please come with me. It's not far from here.", "I'm {name}. I live here. I found a woman who is hurt. Please come and help her."], answers = [
		{"say": "Who are you?", "to": "me", "once": true},
		{"say": "What happened to the woman?", "to": "what", "once": true},
		{"say": "Yes, I'll come and help her.", "police": "Yes, I'll help her. Take me to her, and walk in front.", "to": "come", "do": "goes_along"},
		{"say": "That's not where {name} lives. What are you?", "to": "caught", "do": "is_called_out", "keeps": true, "if": "said_where"},
		{"say": "No. I can't help you.", "to": "no", "do": "is_refused"}]},
	"me": {says = "I'm {whole}. I'm a {work}, and I live in apartment {wrong}. We've met before, haven't we?"},
	"what": {says = "She was hiding from the monster in a closet, and she cut herself badly. She can't get out on her own."},
	"come": {says = "Thank you. Come with me, and stay close.", ends = true},
	"caught": {says = "...", ends = true},
	"opens": {says = "...", ends = true},
	"no": {says = "Please think about it. She doesn't have anybody else.", ends = true}}}

## Among those who wait for a blood test, see TestLine.
const IN_LINE := {start = "asks", nodes = {
	"asks": {says = ["I'm waiting for my blood test, like everybody else.", "You can go before me if you want. I'm not in a hurry."], answers = [
		{"say": "Who are you?", "to": "me", "once": true},
		{"say": "Which flat did you say?", "to": "flat", "once": true},
		{"say": "That's not where {name} lives. What are you?", "to": "caught", "do": "is_called_out", "keeps": true, "if": "said_where"}]},
	"me": {says = "I'm {whole}, a {work} from {wrong}. The soldiers have seen my ID already."},
	"flat": {says = "I live in {wrong}. We met in the elevator once."},
	"caught": {says = "...", ends = true}}}

## Told to go, or with a weapon in view. It takes that a little too calmly.
const THREAT := {start = [["sees_weapon", "shown"], ["", "asks"]], nodes = {
	"asks": {says = ["Why are you so angry with me? I didn't do anything.", "Hey, calm down. What do you want from me?"], answers = [
		{"say": "Show the {weapon}.", "to": "shown", "do": "is_shown_weapon", "if": "can_be_shown"},
		{"say": "Get off this floor. And don't come back.", "to": "no", "do": "is_refused"},
		{"say": "Get out of {area}, and stay out.", "to": "no", "do": "is_refused"},
		{"say": "Never mind."}]},
	"shown": {says = ["Easy. You don't need the {weapon}. I only wanted to talk to you.", "Please put the {weapon} away. Your hands are shaking, and mine aren't."], answers = [
		{"say": "Get off this floor. And don't come back.", "to": "no", "do": "is_refused"},
		{"say": "Get out of {area}, and stay out.", "to": "no", "do": "is_refused"},
		{"say": "Never mind."}]},
	"no": {says = ["But I live here, just like you do.", "All right. I'll go. You didn't have to be so rude about it."], ends = true},
	"opens": {says = "...", ends = true}}}

const LEADS := {start = "asks", nodes = {
	"asks": {says = "She's not far from here now. Are you still coming with me?", answers = [
		{"say": "I'm coming.", "to": "come", "do": "goes_along"},
		{"say": "I changed my mind.", "to": "caught", "do": "is_called_out", "keeps": true}]},
	"come": {says = "Good. It's just a little further.", ends = true},
	"caught": {says = "...", ends = true}}}
