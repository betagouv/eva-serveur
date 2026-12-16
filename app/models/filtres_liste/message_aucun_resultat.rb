module FiltresListe
  class MessageAucunResultat
    def self.pour(filtres)
      return if filtres.empty?

      recherche = filtres.find(&:recherche)&.recherche
      I18n.t("admin.filtres_liste.aucun_resultat.#{cle(recherche, filtres)}", recherche: recherche)
    end

    def self.cle(recherche, filtres)
      return "filtres" if recherche.nil?

      filtres.one? ? "recherche" : "recherche_et_filtres"
    end
    private_class_method :cle
  end
end
