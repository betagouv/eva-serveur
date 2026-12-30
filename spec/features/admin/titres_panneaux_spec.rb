require "rails_helper"

describe "Admin - Titres des panneaux", type: :feature do
  before { connecte(create(:compte_superadmin)) }

  it "titre les panneaux et la barre latérale en h2, sous le titre de la page" do
    visit admin_situation_path(create(:situation_inventaire))

    expect(page).to have_css("h1#page_title")
    expect(page).to have_css("#main_content .panel > h2.panel__titre")
    expect(page).to have_css("#action_items_sidebar_section > h2.panel__titre")
  end
end
