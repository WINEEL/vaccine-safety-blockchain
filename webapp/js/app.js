// Small helpers used by a few pages. No libraries needed.

// <input type="file" data-load-into="textareaId" data-name-into="inputId">
// reads the chosen text file into the textarea and its name into the input.
document.querySelectorAll('input[type=file][data-load-into]').forEach((input) => {
  input.addEventListener('change', () => {
    const file = input.files[0];
    if (!file) return;
    const nameField = document.getElementById(input.dataset.nameInto);
    if (nameField) nameField.value = file.name;
    const reader = new FileReader();
    reader.onload = () => { document.getElementById(input.dataset.loadInto).value = reader.result; };
    reader.readAsText(file, 'UTF-8');
  });
});

// <button data-confirm="Are you sure?"> asks before submitting.
document.querySelectorAll('[data-confirm]').forEach((el) => {
  el.addEventListener('click', (e) => {
    if (!confirm(el.dataset.confirm)) e.preventDefault();
  });
});
