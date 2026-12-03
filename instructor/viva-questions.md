# Viva question bank

Pick 2–3 per student per core challenge, plus 1–2 from the take-homes if time
allows. These probe understanding, not memorised commands — press for a
second answer if the first is a recited script.

## Challenge 1: Recon

1. You scanned with `-sT` instead of `-sS`. What did that cost you, and why
   might it have been the right call here anyway?
2. Pick one `ffuf` hit from your own report. What in the response told you it
   was real, rather than the application's default "not found" page?
3. If I gave you a target with the same services but a different random seed,
   which of your findings would you expect to still hold, and which were
   specific to this instance?

## Challenge 2: Juice Shop

1. Walk me through the basket request step by step: which value would have to
   be true for the server to let you through, and which value did you control?
2. Your SQL injection payload has two closing parentheses before the comment.
   What are they closing, and how did you know how many to use?
3. Show me the one-line fix. Why does a parameterised query stop this and a
   string blocklist would not?
4. What would change in your proof if the token's expiry were five minutes
   instead of an hour?

## Challenge 3: VAmPI

1. What's the difference between the BOLA and the mass-assignment issue — one
   sentence each — and why are they scored differently?
2. You found the signing key by reading source, not by cracking it. Why does
   that distinction matter for how you'd report this to a real vendor?
3. If VAmPI rotated its secret key today, which of your three findings would
   stop working, and which would not?
4. Your forged token has a `sub` claim you changed. What else in the token
   did you leave alone, and would changing `exp` have helped you?

## Challenge 4: Capture

1. Pick one entry in your timeline. What field in the frame told you it was
   the attacker and not the normal user?
2. What is your false-positive candidate, and what made you keep it as benign
   rather than flag it?
3. If the attacker had used the same source address as the normal user, which
   indicator would you have leaned on instead?

## Challenge 5: Triage

1. Run your `triage.py` on a file with one field renamed. What happens, and is
   that the behaviour you want?
2. Give me a concrete pair of findings your merge key would wrongly combine,
   and one it would wrongly keep apart.
3. Why does severity sorting need a stable tiebreaker, and what did you pick?

## Challenge 6: Disclosure

1. Read me your one-paragraph summary. Could someone act on it without
   reading anything else?
2. Which line in your table is an inference rather than something you proved?
   How is a reader supposed to tell the difference?

## Cross-cutting (any student)

1. Which of today's five findings, if any, are the same underlying bug
   reported twice? How do you know they're not the same?
2. If you had ten more minutes on this target, what would you check next and
   why that, specifically?
