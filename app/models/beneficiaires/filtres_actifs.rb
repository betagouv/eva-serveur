module Beneficiaires
  class FiltresActifs
    Filtre = Data.define(:libelle, :q)

    CLES_TAGS = "admin.beneficiaires.filtres.tags".freeze

    def initialize(q, campagnes:, structures:)
      @q = (q || {}).to_h.transform_keys(&:to_s)
      @campagnes = campagnes
      @structures = structures
    end

    def filtres
      [ filtre_recherche,
        filtre_relation(@structures, "evaluations_campagne_compte_structure_id_eq",
                        :structure, :nom),
        filtre_relation(@campagnes, "evaluations_campagne_id_eq", :campagne, :libelle),
        *filtres_suivi,
        filtre_date("created_at_gteq", :depuis),
        filtre_date("created_at_lteq", :avant) ].compact
    end

    private

    def filtre_recherche
      valeur = @q["nom_ou_code_contient"]
      return if valeur.blank?

      filtre(:recherche, valeur, @q.except("nom_ou_code_contient"))
    end

    def filtre_relation(relation, cle, type, attribut)
      id = @q[cle]
      enregistrement = relation.find_by(id: id) if id.present?
      return if enregistrement.nil?

      filtre(type, enregistrement.public_send(attribut), @q.except(cle))
    end

    def filtres_suivi
      statuts = Array(@q["statut_suivi_in"]).compact_blank
      statuts.map do |statut|
        restants = statuts - [ statut ]
        q = restants.any? ? @q.merge("statut_suivi_in" => restants) : @q.except("statut_suivi_in")
        filtre(:suivi, I18n.t("statut_suivi.#{statut}"), q)
      end
    end

    def filtre_date(cle, type)
      date = Date.parse(@q[cle].to_s)
      filtre(type, I18n.l(date, format: :short), @q.except(cle))
    rescue Date::Error
      nil
    end

    def filtre(type, valeur, q)
      Filtre.new(I18n.t("#{CLES_TAGS}.#{type}", valeur: valeur), q)
    end
  end
end
