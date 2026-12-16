module FiltresListe
  # Décrit en tags les filtres appliqués à une liste : chaque tag porte les paramètres
  # de recherche (q) de la liste sans ce filtre. La statistique choisie (scope ActiveAdmin
  # hors de q) a aussi son tag, qui retire le paramètre scope.
  #
  # definitions, dans l'ordre d'affichage :
  #   { type: :recherche, cle:, tag: }
  #   { type: :relation, cle:, tag:, relation:, attribut: }
  #   { type: :liste, cle:, tag:, traduction: }  # valeurs multiples, un tag par valeur
  #   { type: :liste, cle:, tag:, relation:, attribut: }  # idem, libellés lus en base
  #   { type: :liste, cle:, tag: }  # idem, la valeur sert de libellé
  #   { type: :date, cle:, tag: }
  class FiltresActifs
    Filtre = Data.define(:libelle, :q, :parametres_retires, :recherche) do
      def initialize(libelle:, q:, parametres_retires: [], recherche: nil)
        super
      end
    end

    def initialize(q, cles_tags:, definitions:, statistique: nil, traduction_statistiques: nil)
      @q = (q || {}).to_h.transform_keys(&:to_s)
      @cles_tags = cles_tags
      @definitions = definitions
      @statistique = statistique.to_s
      @traduction_statistiques = traduction_statistiques
    end

    def filtres
      filtres = @definitions.flat_map { |definition| Array(filtre_pour(definition)) }.compact
      filtres << filtre_statistique if statistique_choisie?
      filtres
    end

    private

    def statistique_choisie?
      @statistique.present? && @statistique != "all"
    end

    def filtre_statistique
      valeur = I18n.t("#{@traduction_statistiques}.#{@statistique}")
      Filtre.new(I18n.t("#{@cles_tags}.statistiques", valeur: valeur), @q, [ "scope" ])
    end

    def filtre_pour(definition)
      send(:"filtre_#{definition[:type]}", definition[:cle].to_s, definition)
    end

    def filtre_recherche(cle, definition)
      valeur = @q[cle]
      return if valeur.blank?

      filtre(definition[:tag], valeur, @q.except(cle), recherche: valeur)
    end

    def filtre_relation(cle, definition)
      id = @q[cle]
      enregistrement = definition[:relation].find_by(id: id) if id.present?
      return if enregistrement.nil?

      filtre(definition[:tag], enregistrement.public_send(definition[:attribut]), @q.except(cle))
    end

    def filtre_liste(cle, definition)
      valeurs = Array(@q[cle]).compact_blank
      libelles = libelles_liste(valeurs, definition)
      valeurs.filter_map do |valeur|
        next unless libelles.key?(valeur.to_s)

        restantes = valeurs - [ valeur ]
        q = restantes.any? ? @q.merge(cle => restantes) : @q.except(cle)
        filtre(definition[:tag], libelles[valeur.to_s], q)
      end
    end

    def libelles_liste(valeurs, definition)
      if definition[:relation]
        definition[:relation].where(id: valeurs)
                             .to_h { [ it.id.to_s, it.public_send(definition[:attribut]) ] }
      else
        valeurs.to_h { [ it.to_s, libelle_traduit_ou_brut(it, definition[:traduction]) ] }
      end
    end

    def libelle_traduit_ou_brut(valeur, traduction)
      traduction ? I18n.t("#{traduction}.#{valeur}") : valeur.to_s
    end

    def filtre_date(cle, definition)
      date = Date.parse(@q[cle].to_s)
      filtre(definition[:tag], I18n.l(date, format: :short), @q.except(cle))
    rescue Date::Error
      nil
    end

    def filtre(tag, valeur, q, recherche: nil)
      Filtre.new(libelle: I18n.t("#{@cles_tags}.#{tag}", valeur: valeur), q:, recherche:)
    end
  end
end
