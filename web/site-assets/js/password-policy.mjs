export const PASSWORD_LENGTH = 8;
export function validPassword(value) {
  return typeof value === 'string' && value.length === PASSWORD_LENGTH && /^[0-9]{8}$/.test(value);
}
export function editablePassword(value) {
  return typeof value === 'string' && value.length <= PASSWORD_LENGTH && !/[^0-9]/.test(value);
}

// No maxlength: native HTML truncates pasted values before validation.
export function bindNewPasswordField(input, onRejected) {
  let previous = input.value;
  const counter = document.createElement('small');
  counter.setAttribute('aria-live', 'polite');
  input.closest('.field').append(counter);
  const update = () => { counter.textContent = input.value.length + '/' + PASSWORD_LENGTH; };
  input.addEventListener('beforeinput', () => { previous = input.value; });
  input.addEventListener('input', () => {
    if (!editablePassword(input.value)) {
      input.value = previous;
      onRejected();
    } else {
      previous = input.value;
    }
    update();
  });
  update();
}
