module Eva
  module Devise
    class ConfirmationsController < ActiveAdmin::Devise::ConfirmationsController
      layout "inscription_v2"

      def new
        super
        resource.email = params[:email]
      end
    end
  end
end
