// Everything on the page can be read without this file. It starts the film, moves the row of
// fighters, and lets the page do what the game does: whatever happened happens again.
const calm = matchMedia('(prefers-reduced-motion: reduce)')

const hero = document.querySelector('#hero')
const film = hero.querySelector('.film')
const pause = hero.querySelector('.pause')

function showState() {
  pause.classList.toggle('stopped-film', film.paused)
  pause.setAttribute('aria-label', film.paused ? 'Play the film' : 'Pause the film')
}
film.addEventListener('play', showState)
film.addEventListener('pause', showState)
pause.addEventListener('click', () => { film.paused ? film.play().catch(() => {}) : film.pause() })
pause.hidden = false
showState()
if (!calm.matches) film.play().catch(() => {})          // Low Power Mode refuses: the picture stays.

// A tap leaves a ring, and three seconds later the ring comes back.
function ring(x, y, past) {
  const mark = document.createElement('span')
  mark.className = past ? 'ring past' : 'ring'
  mark.style.left = x + 'px'
  mark.style.top = y + 'px'
  mark.addEventListener('animationend', () => mark.remove())
  hero.append(mark)
}
hero.addEventListener('pointerdown', event => {
  if (calm.matches || event.target.closest('a, button')) return
  const box = hero.getBoundingClientRect()
  const x = event.clientX - box.left, y = event.clientY - box.top
  ring(x, y, false)
  setTimeout(() => ring(x, y, true), 3000)
})

const row = document.querySelector('.row')
const arrows = document.querySelectorAll('[data-go]')
function showEnds() {
  arrows[0].disabled = row.scrollLeft < 8
  arrows[1].disabled = row.scrollLeft + row.clientWidth > row.scrollWidth - 8
}
for (const arrow of arrows) {
  arrow.addEventListener('click', () => {
    const step = Math.max(230, Math.floor(row.clientWidth * 0.7 / 230) * 230)
    row.scrollBy({ left: step * arrow.dataset.go, behavior: calm.matches ? 'auto' : 'smooth' })
  })
}
row.addEventListener('scroll', showEnds, { passive: true })
addEventListener('resize', showEnds)
showEnds()
