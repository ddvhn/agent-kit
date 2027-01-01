# The worst real data

Demo data is chosen, without anybody noticing, to make the design look good. Put the worst **plausible** values through the same door as the real ones (the form, the fixture, the API double), never by editing the screen. One set breaks many things at once: spread the values over the first rows. Nonsense («aaaa…» 5,000 long) proves nothing; the longest value the server accepts does. No limit found is itself a finding.

| Kind | Values | Breaks |
| --- | --- | --- |
| Names | the longest allowed; double with a hyphen; one letter; two people with one name; emoji first («🦊 Fox»); combined emoji; lowercase; Vietnamese or Thai marks; Arabic or Hebrew; spaces around and doubled | wraps in mid-word, initials, the row's action pushed off, clipped marks, arrows on the wrong side |
| Words without a break | a long e-mail, link, file name, German compound | everything beside them leaves the row |
| Counts | 0, 1, 2, 5, 21, 1,284 | «1 members», plural forms of the language, no thousands mark |
| Money | 0; 0.01; 7 split by 3; 12,345,678.90; negative; a currency without cents; with three; a long code instead of a sign | cut or overlapping sums, a stray 0.30000000000000004, a sign on the wrong side |
| Lists | none, one, a full page, a page and one, 1,000; all equal; every status at once | no empty state, an empty second page, slow scroll, ragged badges |
| Time | now; midnight; yesterday in another zone; last year; the future | «0 seconds ago», the wrong day |
| Pictures | none, broken, very wide, very tall, transparent on dark, slow | a broken icon, an oval, a jump |
| Missing | every optional field empty, in some rows only | a lone dash, an empty line, uneven rows |
| Text | a line break inside, `<b>`, `&amp;`, 2,000 characters | a doubled row, code on the screen |
| Who | the person themselves, one without rights, one who left | «You» missing, a dead button |

Then the same set at the narrowest width, with text at 200 %, in dark mode, and in the longest language.

**Wrap, cut, or make room**, per field:

- wrap what tells one thing from another (names, titles), at spaces and hyphens;
- cut at the end what is secondary, with the whole text one step away; in the middle what differs at the end (files, addresses);
- **never cut sums, dates, or what is compared**: they get the room, and the words beside them give way.

Report also what held, so that nobody «fixes» it.

Source: after `break-ui` of [Emil Kowalski's skills](https://github.com/emilkowalski/skills) (MIT, read at f5ea3bc, 2027-01-01), in our own words.
