// Focal positions keep the activity visible in wide cards and taller reveals.
const photoFocalPoints = {
  'blue-hour': '50% 64%',
  'listening-bar': '52% 69%',
  bakery: '46% 88%',
  zine: '54% 56%',
  shelves: '58% 54%',
  dance: '50% 73%',
  climb: '64% 32%',
  tasting: '70% 70%',
  gallery: '72% 56%',
};

function experienceArt(quest) {
  return `<div class="scene actor-photo" aria-hidden="true">
    <img src="assets/${quest.id}.jpg" alt="" decoding="async" style="object-position:${photoFocalPoints[quest.id]}">
  </div>`;
}
