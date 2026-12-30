require "rails_helper"

describe "Admin - Liens d'évitement", :js, type: :feature do
  let(:compte) { create(:compte_superadmin, :acceptee, :structure_avec_admin) }

  before do
    connecte(compte)
    # En mode JS, la connexion n'est pas terminée au retour de connecte
    page.assert_current_path(admin_dashboard_path)
    page.current_window.resize_to(1400, 700)
    charge_dsfr
  end

  after { page.current_window.resize_to(1400, 1400) }

  # En test, les imports du DSFR visent un asset_host fictif : sans ce chargement,
  # ni les points de rupture ni la mise en page des liens d'évitement ne s'appliquent.
  def charge_dsfr
    page.evaluate_async_script(<<~JS)
      const fini = arguments[0];
      const feuille = document.createElement("link");
      feuille.rel = "stylesheet";
      feuille.href = "/dsfr/dsfr.min.css";
      feuille.onload = () => fini(true);
      feuille.onerror = () => fini(false);
      document.head.prepend(feuille);
    JS
  end

  def visite(chemin)
    visit chemin
    expect(page).to have_css("#skiplink", visible: :all)
    charge_dsfr
  end

  def active_lien(ancre)
    page.execute_script("document.querySelector(`#skiplink a[href='##{ancre}']`).focus()")
    page.driver.browser.action.send_keys(:enter).perform
  end

  def haut_element_actif
    page.evaluate_script("document.activeElement.getBoundingClientRect().top")
  end

  def haut_titre
    page.evaluate_script("document.querySelector('#page_title').getBoundingClientRect().top")
  end

  # Firefox calcule le défilement avant de replier les liens : s'ils décalaient la page,
  # il s'arrêterait trop bas et masquerait la cible.
  it "s'affichent au-dessus de l'en-tête, sans décaler la page" do
    position = "document.querySelector('#navigation-principale').getBoundingClientRect().top"
    position_initiale = page.evaluate_script(position)

    page.execute_script("document.querySelector('#skiplink a').focus()")

    expect(page).to have_css("#skiplink a:focus")
    expect(page.evaluate_script(position)).to eq(position_initiale)
    expect(page.evaluate_script(<<~JS)).to be(true)
      [...document.querySelectorAll('#skiplink a')].every((lien) => {
        const { left, top, width, height } = lien.getBoundingClientRect();
        return document.elementFromPoint(left + width / 2, top + height / 2) === lien;
      })
    JS
  end

  %w[navigation-principale pied-de-page].each do |ancre|
    it "le lien vers ##{ancre} amène le focus dans la zone visible, sans rechargement" do
      page.execute_script("window.pageInitiale = true")
      active_lien(ancre)
      page.driver.browser.action.send_keys(:tab).perform

      expect(page).to have_css("##{ancre} :focus")
      expect(haut_element_actif).to be >= 0
      expect(page.evaluate_script("window.pageInitiale")).to be(true)
    end
  end

  describe "le lien Contenu" do
    it "mène au titre de la page puis à l'élément qui le suit" do
      visite admin_campagnes_path

      active_lien("page_title")

      expect(page).to have_current_path(/#page_title\z/, url: true)
      expect(haut_titre).to be >= 0
      page.driver.browser.action.send_keys(:tab).perform
      expect(page).to have_css("#titlebar_right a:focus")
    end

    it "mène au contenu quand il porte lui-même le titre de la page" do
      visite admin_campagne_path(create(:campagne, compte: compte))

      active_lien("active_admin_content")
      page.driver.browser.action.send_keys(:tab).perform

      expect(page).to have_css("#active_admin_content :focus")
      expect(haut_element_actif).to be >= 0
    end
  end

  describe "quand le menu est replié derrière son bouton" do
    before { page.current_window.resize_to(500, 700) }

    it "le lien Menu place le focus sur le bouton qui l'ouvre" do
      active_lien("navigation-principale")

      expect(page).to have_css("#header-menu-btn:focus")
    end
  end
end
