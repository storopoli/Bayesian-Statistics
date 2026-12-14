// The slides as one PDF. The HTML deck (html-deck.typ) is made from the same
// parts (deck.typ).

#import "deck.typ": *

#show: deck-setup

#front-matter

#for lecture in lectures {
  include lecture.file
}

#bibliography-slide
