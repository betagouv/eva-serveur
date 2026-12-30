window.addEventListener('load', () => {
  let body_connecte = document.querySelector("body.logged_in")
  if(!body_connecte) return;

  const ancreContenu = document.getElementById('page_title') ? 'page_title' : 'active_admin_content';

  const skiplinks = document.createElement('div');
  skiplinks.className = 'fr-skiplinks';
  skiplinks.id = 'skiplink';
  skiplinks.innerHTML = `
    <nav class="fr-container" role="navigation" aria-label="Accès rapide">
      <ul class="fr-skiplinks__list">
        <li><a class="fr-link" href="#${ancreContenu}">Contenu</a></li>
        <li><a class="fr-link" href="#navigation-principale">Menu</a></li>
        <li><a class="fr-link" href="#pied-de-page">Pied de page</a></li>
      </ul>
    </nav>
  `;
  body_connecte.insertBefore(skiplinks, body_connecte.firstChild);

  skiplinks.querySelector('a[href="#navigation-principale"]').addEventListener('click', (evenement) => {
    const boutonMenu = document.getElementById('header-menu-btn');
    const menuReplie = boutonMenu && boutonMenu.offsetParent !== null;
    if(!menuReplie) return;

    evenement.preventDefault();
    boutonMenu.focus();
  });
});
