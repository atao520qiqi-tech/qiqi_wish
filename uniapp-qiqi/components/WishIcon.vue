<template>
  <view class="wish-icon" aria-hidden="true" :style="shape" />
</template>

<script>
const paths = {
  heart: 'M12 21S2 15 2 8.3A5.3 5.3 0 0112 6a5.3 5.3 0 0110 2.3C22 15 12 21 12 21Z',
  script: 'M9 18C-2 8 7 1 11 9 18-3 27 8 9 21M3 4l-1-2M20 15l2-1',
  search: 'M17 10.2a6.8 6.8 0 11-13.6 0 6.8 6.8 0 1113.6 0Zm-2 5 6 6',
  music: 'M9 17V5l11-2v12M9 17c0 4-7 5-7 1 0-3 5-4 7-3M20 15c0 4-7 5-7 1 0-3 5-4 7-3M9 9l11-2',
  stars: 'M9.5 5Q10 13 17 14Q10 15 9.5 22Q8 15 2 14Q8 13 9.5 5ZM18 1Q18 6 22 6Q18 7 18 11Q17 7 14 6Q17 6 18 1Z',
  mail: 'M4 4h16a2 2 0 012 2v12a2 2 0 01-2 2H4a2 2 0 01-2-2V6a2 2 0 012-2ZM3 6l7 6q2 2 4 0l7-6M3 18l5-5M21 18l-5-5',
  bag: 'M4.5 7h15l1.5 12q0 2-2 2H5q-2 0-2-2ZM8 9V6a4 4 0 018 0v3M9 14c0-2 2-2 3-1 1-1 3-1 3 1q0 1.5-3 3.5-3-2-3-3.5Z',
  plane: 'M2 10 22 2l-8 20-4-8-8-4ZM10 14 21 3',
  shuffle: 'M3 6h3c6 0 6 12 12 12h3m-3-3 3 3-3 3M3 18h3q2 0 4-3M14 9q2-3 4-3h3m-3-3 3 3-3 3',
  plus: 'M5 12h14M12 5v14',
  minus: 'M5 12h14',
  close: 'M6 6l12 12M6 18 18 6',
  back: 'M15 5l-7 7 7 7',
  copy: 'M9 8h10q2 0 2 2v9q0 2-2 2H9q-2 0-2-2v-9q0-2 2-2ZM4 16H3V5q0-2 2-2h11v1',
  tick: 'M4 12l5 5L20 6'
}
const styles = {}
export default {
  props: { name: String, solid: Boolean },
  computed: {
    shape() {
      const k = this.name + this.solid
      if (!styles[k]) {
        const svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="' + paths[this.name] +
          '" fill="' + (this.solid ? 'black' : 'none') + '" stroke="black" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/></svg>'
        const mask = 'url("data:image/svg+xml,' + encodeURIComponent(svg) + '")'
        styles[k] = { WebkitMaskImage: mask, maskImage: mask }
      }
      return styles[k]
    }
  }
}
</script>

<style>
.wish-icon {
  width: 1em; height: 1em; display: inline-block; flex: none;
  background: currentColor; -webkit-mask-size: contain; mask-size: contain;
  -webkit-mask-repeat: no-repeat; mask-repeat: no-repeat; vertical-align: middle;
}
</style>
