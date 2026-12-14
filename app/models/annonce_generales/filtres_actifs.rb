module AnnonceGenerales
  class FiltresActifs
    def initialize(q)
      @filtres_actifs = FiltresListe::FiltresActifs.new(
        q, cles_tags: "admin.annonce_generales.filtres.tags",
           definitions: [
             { type: :recherche, cle: "texte_contient", tag: :recherche },
             { type: :liste, cle: "afficher_in", tag: :affichage,
               traduction: "admin.annonce_generales.filtres.affichages" },
             { type: :date, cle: "created_at_gteq", tag: :depuis },
             { type: :date, cle: "created_at_lteq", tag: :avant }
           ]
      )
    end

    delegate :filtres, to: :@filtres_actifs
  end
end
