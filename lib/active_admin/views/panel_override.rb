# Les titres des panneaux et de la barre latérale (SidebarSection hérite de Panel) sont des h2,
# sous le h1 de la page. ActiveAdmin écrit un h3 en dur : on redéfinit sa méthode build.
ActiveAdmin::Views::Panel.class_eval do
  def build(title, attributes = {})
    super(attributes)
    add_class "panel"
    @title = h2(title.to_s, class: "panel__titre")
    @contents = div(class: "panel_contents")
  end
end
