const app = document.getElementById('app');
const form = document.getElementById('gangForm');
const statusBox = document.getElementById('status');
const closeBtn = document.getElementById('closeBtn');
const fillAllBtn = document.getElementById('fillAllBtn');

const resource = typeof GetParentResourceName === 'function'
  ? GetParentResourceName()
  : 'creally_gangs';

const post = async (event, data = {}) => {
  const response = await fetch(`https://${resource}/${event}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json; charset=UTF-8' },
    body: JSON.stringify(data)
  });

  return response.json();
};

const setStatus = (message) => {
  statusBox.textContent = message || '';
};

const setCoord = async (fieldName) => {
  const result = await post('getCoords');

  if (!result || !result.ok) {
    setStatus('Could not read your current location.');
    return;
  }

  const field = form.elements[fieldName];
  if (field) {
    field.value = result.coords.text;
  }
};

const allCoordFields = [
  'bossCoords',
  'stashCoords',
  'blockCoords',
  'protectionCoords',
  'traphouseCoords'
];

window.addEventListener('message', (event) => {
  const data = event.data || {};

  if (data.action === 'open') {
    app.classList.remove('hidden');

    if (data.coords) {
      const text = `${Number(data.coords.x).toFixed(2)}, ${Number(data.coords.y).toFixed(2)}, ${Number(data.coords.z).toFixed(2)}`;
      allCoordFields.forEach((field) => {
        if (form.elements[field] && !form.elements[field].value) {
          form.elements[field].value = text;
        }
      });
    }

    if (data.defaults) {
      for (const [key, value] of Object.entries(data.defaults)) {
        if (form.elements[key] && form.elements[key].value === '') {
          form.elements[key].value = value;
        }
      }
    }
  }

  if (data.action === 'close') {
    app.classList.add('hidden');
  }
});

document.addEventListener('keydown', async (event) => {
  if (event.key === 'Escape') {
    app.classList.add('hidden');
    await post('close');
  }
});

closeBtn.addEventListener('click', async () => {
  app.classList.add('hidden');
  await post('close');
});

fillAllBtn.addEventListener('click', async () => {
  const result = await post('getCoords');

  if (!result || !result.ok) {
    setStatus('Could not read your current location.');
    return;
  }

  allCoordFields.forEach((field) => {
    if (form.elements[field]) {
      form.elements[field].value = result.coords.text;
    }
  });
});

document.querySelectorAll('[data-coord]').forEach((button) => {
  button.addEventListener('click', () => setCoord(button.dataset.coord));
});

form.addEventListener('submit', async (event) => {
  event.preventDefault();

  const data = Object.fromEntries(new FormData(form).entries());

  data.createProtection = form.elements.createProtection.checked;
  data.createTraphouse = form.elements.createTraphouse.checked;

  const numberFields = [
    'blockColor',
    'blockRadius',
    'blockMapWidth',
    'blockMapHeight',
    'stashSlots',
    'stashWeight',
    'stashMinGrade'
  ];

  numberFields.forEach((field) => {
    if (data[field] !== undefined && data[field] !== '') {
      data[field] = Number(data[field]);
    }
  });

  setStatus('Creating gang...');

  const result = await post('createGang', data);

  setStatus(result && result.message ? result.message : 'Done.');

  if (result && result.ok) {
    form.reset();
    app.classList.add('hidden');
  }
});
