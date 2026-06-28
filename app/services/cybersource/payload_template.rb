# frozen_string_literal: true

module Cybersource
  module PayloadTemplate
    module_function

    def default(origin:)
      {
        "targetOrigins" => [origin],
        "allowedCardNetworks" => ["VISA", "MASTERCARD"],
        "allowedPaymentTypes" => ["PANENTRY"],
        "country" => "VN",
        "locale" => "en_US",
        "captureMandate" => {
          "billingType" => "FULL",
          "requestEmail" => false,
          "requestPhone" => false,
          "requestShipping" => false,
          "showAcceptedNetworkIcons" => true,
          "requestSaveCredentials" => false
        },
        "completeMandate" => {
          "type" => "CAPTURE",
          "decisionManager" => false,
          "consumerAuthentication" => "3DS"
        },
        "data" => {
          "orderInformation" => {
            "amountDetails" => {
              "totalAmount" => "10.00",
              "currency" => "USD"
            }
          }
        }
      }
    end
  end
end
