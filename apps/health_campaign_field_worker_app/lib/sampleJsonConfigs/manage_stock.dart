final dynamic sampleInventoryFlows = {
  "name": "INVENTORY",
  "initialPage": "manageStock",
  "project": "CMP-2026-03-17-000196",
  "version": 1,
  "disabled": false,
  "isSelected": true,
  "flows": [
    {
      "screenType": "TEMPLATE",
      "name": "manageStock",
      "heading": "APP_CONFIG_INVENTORY_manageStock_HEADING",
      "header": [
        {
          "format": "backLink",
          "label": "APP_CONFIG_INVENTORY_manageStock_BACK_BUTTON_LABEL",
          "onAction": [
            {
              "actionType": "BACK_NAVIGATION",
              "properties": {"name": "HOME", "type": "HOME"}
            }
          ]
        }
      ],
      "footer": [
        {
          "format": "button",
          "label":
              "APP_CONFIG_INVENTORY_manageStock_VIEW_TRANSACTIONS_FOOTER_BUTTON_LABEL",
          "properties": {
            "type": "primary",
            "size": "large",
            "mainAxisSize": "max",
            "mainAxisAlignment": "center"
          },
          "onAction": [
            {
              "actionType": "NAVIGATION",
              "properties": {
                "type": "TEMPLATE",
                "name": "viewTransaction",
                "navigationMode": "popUntilAndPush",
                "popUntilPageName": "viewTransaction",
                "data": []
              }
            }
          ]
        }
      ],
      "initActions": [
        {
          "actionType": "SEARCH_EVENT",
          "properties": {
            "type": "SEARCH_EVENT",
            "name": "projectFacility",
            "awaitResults": true,
            "skipAccumulatedFilters": true,
            "data": [
              {
                "key": "projectId",
                "value": "{{singleton.selectedProject.id}}",
                "operation": "equals"
              }
            ]
          }
        }
      ],
      "wrapperConfig": {
        "wrapperName": "InventoryWrapper",
        "groupByType": true,
        "rootEntity": "ProjectFacilityModel",
        "filters": [
          {
            "field": "additionalFields.fields.facilityLevel",
            "notEquals": "site"
          }
        ],
        "relations": [
          {
            "name": "facility",
            "entity": "FacilityModel",
            "match": {"field": "id", "equalsFrom": "facilityId"}
          },
          {
            "name": "productVariant",
            "entity": "ProductVariantModel",
            "match": {"field": "id", "equalsFrom": "resource"}
          }
        ],
        "searchConfig": {
          "primary": "projectFacility",
          "select": ["projectFacility", "productVariant", "stock"]
        }
      },
      "body": [
        {
          "format": "menu_card",
          "heading":
              "APP_CONFIG_INVENTORY_manageStock_RECORD_STOCK_RECEIPT_HEADING",
          "description":
              "APP_CONFIG_INVENTORY_manageStock_CREATE_RECORDS_FOR_STOCK_RECEIVED_AT_THE_WAREHOUSE_DESCRIPTION",
          "icon": "FileDownload",
          "onAction": [
            {
              "actionType": "NAVIGATION",
              "properties": {
                "type": "TEMPLATE",
                "name": "incomingTransactions",
                "data": []
              }
            }
            // {
            //   "actionType": "NAVIGATION",
            //   "properties": {
            //     "type": "FORM",
            //     "name": "RECORDSTOCK",
            //     "data": [
            //       {"key": "stockEntryType", "value": "RECEIPT"},
            //       {"key": "transactionType", "value": "RECEIVED"},
            //       {"key": "primaryRole", "value": "RECEIVER"},
            //       {"key": "secondaryRole", "value": "SENDER"},
            //       {
            //         "key": "mrnNumber",
            //         "value": "{{fn:generateUniqueMaterialNoteNumber()}}"
            //       }
            //     ]
            //   }
            // }
          ]
        },
        {
          "format": "menu_card",
          "heading":
              "APP_CONFIG_INVENTORY_manageStock_RECORD_STOCK_ISSUED_HEADING",
          "description":
              "APP_CONFIG_INVENTORY_manageStock_CREATE_RECORDS_FOR_STOCK_SENT_OUT_FROM_THE_WAREHOUSE_DESCRIPTION",
          "icon": 'FileUpload',
          "onAction": [
            {
              "actionType": "NAVIGATION",
              "properties": {
                "type": "TEMPLATE",
                "name": "returnOrIssueSelection",
                "data": []
              }
            }
          ]
        },
        {
          "format": "menu_card",
          "heading":
              "APP_CONFIG_INVENTORY_manageStock_RECORD_STOCK_DAMAGED_HEADING",
          "visible": "{{fn:hasRole('WAREHOUSE_MANAGER')}} == false",
          "description":
              "APP_CONFIG_INVENTORY_manageStock_RECORD_THE_LIST_OF_RESOURCES_DAMAGED_DURING_CAMPAIGN_OPERATIONS_DESCRIPTION",
          "icon": 'Store',
          "onAction": [
            {
              "actionType": "NAVIGATION",
              "properties": {
                "type": "FORM",
                "name": "RECORDSTOCK",
                "data": [
                  {"key": "stockEntryType", "value": "DAMAGED"},
                  {"key": "transactionType", "value": "DISPATCHED"},
                  {"key": "primaryRole", "value": "SENDER"},
                  {"key": "secondaryRole", "value": "RECEIVER"},
                  {
                    "key": "mrnNumber",
                    "value": "{{fn:generateUniqueMaterialNoteNumber()}}"
                  }
                ]
              }
            }
          ]
        },
        {
          "format": "menu_card",
          "heading":
              "APP_CONFIG_INVENTORY_manageStock_RECORD_STOCK_LOSS_HEADING",
          "visible": "{{fn:hasRole('DISTRIBUTOR')}} == true",
          "description":
              "APP_CONFIG_INVENTORY_manageStock_RECORD_THE_LIST_OF_RESOURCES_LOST_DURING_CAMPAIGN_OPERATIONS_DESCRIPTION",
          "icon": 'Store',
          "onAction": [
            {
              "actionType": "NAVIGATION",
              "properties": {
                "type": "FORM",
                "name": "RECORDSTOCK",
                "data": [
                  {"key": "stockEntryType", "value": "LOSS"},
                  {"key": "transactionType", "value": "DISPATCHED"},
                  {"key": "primaryRole", "value": "SENDER"},
                  {"key": "secondaryRole", "value": "RECEIVER"},
                  {
                    "key": "mrnNumber",
                    "value": "{{fn:generateUniqueMaterialNoteNumber()}}"
                  }
                ]
              }
            }
          ]
        },
        {
          "format": "menu_card",
          "heading": "INVENTORY_RECORD_LESS_EXCESS_HEADING",
          "description": "INVENTORY_RECORD_LESS_EXCESS_DESCRIPTION",
          "visible": "{{fn:hasRole('DISTRIBUTOR')}} == true",
          "icon": "Store",
          "onAction": [
            {
              "actionType": "NAVIGATION",
              "properties": {
                "type": "FORM",
                "name": "RECORDLESSEXCESS",
                "data": [
                  {"key": "stockEntryType", "value": "LESS_EXCESS"},
                  {"key": "transactionType", "value": "RECEIVED"},
                  {"key": "primaryRole", "value": "SENDER"},
                  {"key": "secondaryRole", "value": "RECEIVER"},
                  {
                    "key": "mrnNumber",
                    "value": "{{fn:generateUniqueMaterialNoteNumber()}}"
                  }
                ]
              }
            }
          ]
        },
      ]
    },
    {
      "screenType": "TEMPLATE",
      "name": "returnOrIssueSelection",
      "heading": "APP_CONFIG_INVENTORY_returnOrIssueSelection_HEADING",
      "header": [
        {
          "format": "backLink",
          "label": "CORE_COMMON_BACK",
          "onAction": [
            {"actionType": "BACK_NAVIGATION", "properties": {}}
          ]
        }
      ],
      "initActions": [
        {
          "actionType": "SEARCH_EVENT",
          "properties": {
            "type": "SEARCH_EVENT",
            "name": "stockSearch",
            "primary": "stock",
            "select": ["stock"],
            "awaitResults": true,
            "skipAccumulatedFilters": true,
            "data": [
              {
                "key": "tenantId",
                "value": "{{singleton.tenantId}}",
                "operation": "equals",
                "root": "stock"
              }
            ]
          }
        }
      ],
      "footer": [
        {
          "format": "button",
          "label":
              "APP_CONFIG_INVENTORY_returnOrIssueSelection_NEXT_BUTTON_LABEL",
          "properties": {
            "type": "primary",
            "size": "large",
            "mainAxisSize": "max",
            "mainAxisAlignment": "center"
          },
          "onAction": [
            {
              "condition": {"expression": "transactionType == ISSUED"},
              "actions": [
                {
                  "actionType": "NAVIGATION",
                  "properties": {
                    "type": "FORM",
                    "name": "RECORDSTOCK",
                    "data": [
                      {"key": "stockEntryType", "value": "ISSUED"},
                      {"key": "transactionType", "value": "DISPATCHED"},
                      {"key": "primaryRole", "value": "SENDER"},
                      {"key": "secondaryRole", "value": "RECEIVER"},
                      {
                        "key": "mrnNumber",
                        "value": "{{fn:generateUniqueMaterialNoteNumber()}}"
                      },
                      {
                        "key": "stockBalances",
                        "value": "{{fn:getAllStockBalances()}}"
                      }
                    ]
                  }
                }
              ]
            },
            {
              "condition": {"expression": "transactionType == RETURNED"},
              "actions": [
                {
                  "actionType": "NAVIGATION",
                  "properties": {
                    "type": "FORM",
                    "name": "RECORDSTOCK",
                    "data": [
                      {"key": "stockEntryType", "value": "RETURNED"},
                      {"key": "transactionType", "value": "DISPATCHED"},
                      {"key": "primaryRole", "value": "SENDER"},
                      {"key": "secondaryRole", "value": "RECEIVER"},
                      {
                        "key": "mrnNumber",
                        "value": "{{fn:generateUniqueMaterialNoteNumber()}}"
                      },
                      {
                        "key": "stockBalances",
                        "value": "{{fn:getAllStockBalances()}}"
                      },
                      {
                        "key": "isDistributor",
                        "value": "{{fn:hasRole('DISTRIBUTOR')}}"
                      }
                    ]
                  }
                }
              ]
            }
          ]
        }
      ],
      "body": [
        {
          "format": "card",
          "children": [
            {
              "type": "template",
              "format": "dropdownTemplate",
              "label":
                  "APP_CONFIG_INVENTORY_returnOrIssueSelection_TRANSACTION_TYPE_LABEL",
              "fieldName": "transactionType",
              "valueKey": "code",
              "enums": [
                {
                  "name":
                      "APP_CONFIG_INVENTORY_returnOrIssueSelection_OPTION_ISSUED",
                  "code": "ISSUED"
                },
                {
                  "name":
                      "APP_CONFIG_INVENTORY_returnOrIssueSelection_OPTION_RETURNED",
                  "code": "RETURNED"
                }
              ],
              "visible": "{{fn:hasRole('DISTRIBUTOR')}} == false",
            },
            {
              "type": "template",
              "format": "dropdownTemplate",
              "label":
                  "APP_CONFIG_INVENTORY_returnOrIssueSelection_TRANSACTION_TYPE_LABEL",
              "fieldName": "transactionType",
              "valueKey": "code",
              "enums": [
                {
                  "name":
                      "APP_CONFIG_INVENTORY_returnOrIssueSelection_OPTION_RETURNED",
                  "code": "RETURNED"
                }
              ],
              "visible": "{{fn:hasRole('DISTRIBUTOR')}} == true",
              "showWhenSingleOption": true
            }
          ]
        },
      ]
    },
    {
      "screenType": "TEMPLATE",
      "name": "stockScanConfirm",
      "heading": "INVENTORY_SCAN_CONFIRM_HEADING",
      "description": "INVENTORY_SCAN_CONFIRM_DESCRIPTION",
      "header": [
        {
          "format": "backLink",
          "label": "CORE_COMMON_BACK",
          "onAction": [
            {"actionType": "BACK_NAVIGATION", "properties": {}}
          ]
        }
      ],
      "initActions": [
        {
          "actionType": "SEARCH_EVENT",
          "properties": {
            "type": "SEARCH_EVENT",
            "name": "stock",
            "awaitResults": true,
            "skipAccumulatedFilters": true,
            "data": [
              {
                "key": "receiverId",
                "value": "{{fn:getUserFacilityId()}}",
                "operation": "equals"
              },
              {
                "key": "transactionType",
                "value": "RECEIVED",
                "operation": "equals"
              },
              {
                "key": "additionalFields",
                "value": "{{navigation.clientReferenceId}}",
                "operation": "matches"
              }
            ]
          }
        }
      ],
      "wrapperConfig": {
        "wrapperName": "StockScanConfirmWrapper",
        "groupByType": true,
        "rootEntity": "StockModel",
        "filters": [],
        "relations": [
          {"name": "stock", "entity": "StockModel"}
        ],
        "searchConfig": {
          "primary": "stock",
          "select": ["stock"]
        }
      },
      "body": [
        {
          "format": "infoCard",
          "visible":
              "{{fn:isEmpty(navigation.clientReferenceId)}} == true || {{fn:isEmpty(navigation.productVariantId)}} == true || {{fn:isEmpty(navigation.quantity)}} == true || {{fn:isEmpty(navigation.receiverId)}} == true || {{fn:isEmpty(navigation.senderId)}} == true",
          "type": "error",
          "label": "INVENTORY_SCAN_INVALID_PAYLOAD_LABEL",
          "description": "INVENTORY_SCAN_INVALID_PAYLOAD_DESCRIPTION"
        },
        {
          // Operands are quoted because a null receiverId interpolates to an
          // empty string, and a bare `&& != CFAC-x` is a syntax error that
          // makes FormulaParser fail the WHOLE expression — which
          // ConditionalEvaluator then reports as false. Quoting keeps it a
          // valid string comparison. The `isEmpty` guard then reports an
          // absent receiverId as an invalid payload above rather than as a
          // mismatch.
          "format": "infoCard",
          "visible":
              "{{fn:isEmpty(navigation.receiverId)}} == false && '{{navigation.receiverId}}' != '{{fn:getUserFacilityId()}}'",
          "type": "error",
          "label": "INVENTORY_SCAN_RECEIVER_MISMATCH_LABEL",
          "description": "INVENTORY_SCAN_RECEIVER_MISMATCH_DESCRIPTION"
        },
        {
          "format": "infoCard",
          "visible":
              "{{fn:isEmpty(navigation.boundaryCode)}} == false && {{fn:isScanBoundaryOutOfScope(navigation.boundaryCode)}} == true",
          "type": "error",
          "label": "INVENTORY_SCAN_BOUNDARY_MISMATCH_LABEL",
          "description": "INVENTORY_SCAN_BOUNDARY_MISMATCH_DESCRIPTION"
        },
        {
          // Gated on clientReferenceId being present. The initActions search
          // filters on `additionalFields matches {{navigation.clientReferenceId}}`,
          // so a null reference degenerates into a match-anything filter and
          // this card claims "already received" for a payload that was never
          // a receipt at all.
          "format": "infoCard",
          "visible":
              "{{fn:isEmpty(navigation.clientReferenceId)}} == false && {{fn:hasResults('StockModel')}} == true",
          "type": "warning",
          "label": "INVENTORY_SCAN_ALREADY_RECEIVED_LABEL",
          "description": "INVENTORY_SCAN_ALREADY_RECEIVED_DESCRIPTION"
        },
        {
          // Hidden for an invalid payload — every row interpolates to empty,
          // so the card renders as a blank white box under the error.
          "hidden":
              "{{fn:isEmpty(navigation.clientReferenceId)}} == true || {{fn:isEmpty(navigation.productVariantId)}} == true || {{fn:isEmpty(navigation.quantity)}} == true || {{fn:isEmpty(navigation.receiverId)}} == true || {{fn:isEmpty(navigation.senderId)}} == true",
          "format": "card",
          "children": [
            {
              "format": "labelPairList",
              "data": [
                {
                  "key": "INVENTORY_SENDER_LABEL",
                  "value": "{{fn:getFacilityName(navigation.senderId)}}"
                },
                {
                  "key": "INVENTORY_QUANTITY_LABEL",
                  "value": "{{navigation.quantity}}"
                },
                {"key": "INVENTORY_SKU_LABEL", "value": "{{navigation.sku}}"},
                {
                  "key": "INVENTORY_BATCH_LABEL",
                  "value": "{{navigation.batchNumber}}"
                },
                {
                  "key": "INVENTORY_EXPIRY_LABEL",
                  "value": "{{navigation.expiryDate}}"
                },
                {
                  "key": "INVENTORY_WAYBILL_LABEL",
                  "value": "{{navigation.waybillNumber}}"
                }
              ]
            }
          ]
        }
      ],
      "footer": [
        {
          "format": "button",
          "label": "INVENTORY_SCAN_CONFIRM_RECEIVE_LABEL",
          // The leading group rejects a payload that decoded as JSON but
          // isn't a dispatch QR. `parseJson` on the scanner only guarantees a
          // JSON *object*, so an unrelated QR such as `{"a":1}` reaches this
          // screen with every nav param empty. The mismatch and boundary
          // clauses are each gated on their own field being present, so none
          // of them fired, Confirm stayed tappable, and stockScanReceipt —
          // pure `__context:` passthrough with no validation — persisted a
          // RECEIVED row with a null product and null quantity.
          //
          // The receiverId comparison operands are quoted: a null receiverId
          // interpolates to an empty string, and a bare `&& != CFAC-x` is a
          // syntax error that makes FormulaParser fail the ENTIRE expression,
          // which ConditionalEvaluator then reports as false
          // (conditional_evaluator.dart:152). That silently discarded every
          // other clause here, including `hasResults`, which is why the
          // button stayed live even when the already-received card was shown.
          "disabled":
              "({{fn:isEmpty(navigation.clientReferenceId)}} == true || {{fn:isEmpty(navigation.productVariantId)}} == true || {{fn:isEmpty(navigation.quantity)}} == true || {{fn:isEmpty(navigation.receiverId)}} == true || {{fn:isEmpty(navigation.senderId)}} == true) || ({{fn:isEmpty(navigation.receiverId)}} == false && '{{navigation.receiverId}}' != '{{fn:getUserFacilityId()}}') || {{fn:hasResults('StockModel')}} == true || ({{fn:isEmpty(navigation.boundaryCode)}} == false && {{fn:isScanBoundaryOutOfScope(navigation.boundaryCode)}} == true)",
          "properties": {
            "type": "primary",
            "size": "large",
            "mainAxisSize": "max",
            "mainAxisAlignment": "center"
          },
          "onAction": [
            {
              "actionType": "FETCH_TRANSFORMER_CONFIG",
              "properties": {
                "configName": "stockScanReceipt",
                "forceCreate": true,
                "data": [
                  {"key": "stockEntryType", "value": "RECEIPT"},
                  {"key": "transactionType", "value": "RECEIVED"},
                  {"key": "primaryRole", "value": "RECEIVER"},
                  {"key": "secondaryRole", "value": "SENDER"},
                  {
                    "key": "mrnNumber",
                    "value": "{{fn:generateUniqueMaterialNoteNumber()}}"
                  },
                  {
                    "key": "senderFacilityId",
                    "value": "{{navigation.senderId}}"
                  },
                  {
                    "key": "productVariantId",
                    "value": "{{navigation.productVariantId}}"
                  },
                  {
                    "key": "userFacilityId",
                    "value": "{{fn:getUserFacilityId()}}"
                  },
                  {
                    "key": "userFacilityType",
                    "value": "{{fn:getUserFacilityType()}}"
                  },
                  {"key": "sku", "value": "{{navigation.sku}}"},
                  {"key": "quantity", "value": "{{navigation.quantity}}"},
                  {
                    "key": "waybillNumber",
                    "value": "{{navigation.waybillNumber}}"
                  },
                  {"key": "batchNumber", "value": "{{navigation.batchNumber}}"},
                  {"key": "expiryDate", "value": "{{navigation.expiryDate}}"},
                  {"key": "comments", "value": "{{navigation.comments}}"},
                  {
                    "key": "dispatchClientReferenceId",
                    "value": "{{navigation.clientReferenceId}}"
                  },
                  {
                    "key": "boundaryCode",
                    "value": "{{navigation.boundaryCode}}"
                  }
                ],
                "onError": [
                  {
                    "actionType": "SHOW_TOAST",
                    "properties": {"message": "Failed to fetch config."}
                  }
                ]
              }
            },
            {
              "actionType": "CREATE_EVENT",
              "properties": {
                "entity": "STOCK",
                "onError": [
                  {
                    "actionType": "SHOW_TOAST",
                    "properties": {"message": "Failed to create receipt."}
                  }
                ]
              }
            },
            {
              "actionType": "UPDATE_STOCK_BALANCE",
              "properties": {
                "entity": "STOCK",
                "onError": [
                  {
                    "actionType": "SHOW_TOAST",
                    "properties": {"message": "Failed to update stock balance."}
                  }
                ]
              }
            },
            {
              "actionType": "SHOW_TOAST",
              "properties": {
                "message": "INVENTORY_STOCK_RECEIVED_SUCCESS",
                "type": "success"
              }
            },
            {
              "actionType": "NAVIGATION",
              "properties": {
                "type": "TEMPLATE",
                "name": "manageStock",
                "navigationMode": "popUntilAndReplace",
                "popUntilPageName": "manageStock"
              }
            }
          ]
        }
      ]
    },
    {
      "screenType": "FORM",
      "name": "RECORDSTOCK",
      "project": "CMP-2026-03-17-000196",
      "version": 1,
      "disabled": false,
      "isSelected": true,
      "initActions": [
        {
          "actionType": "SEARCH_EVENT",
          "properties": {
            "type": "SEARCH_EVENT",
            "name": "projectFacility",
            "awaitResults": true,
            "skipAccumulatedFilters": true,
            "data": [
              {
                "key": "projectId",
                "value": "{{singleton.selectedProject.id}}",
                "operation": "equals"
              }
            ]
          }
        }
      ],
      "wrapperConfig": {
        "wrapperName": "InventoryWrapper",
        "groupByType": true,
        "rootEntity": "ProjectFacilityModel",
        "filters": [
          {
            "field": "additionalFields.fields.facilityLevel",
            "notEquals": "site"
          }
        ],
        "relations": [
          {
            "name": "facility",
            "entity": "FacilityModel",
            "match": {"field": "id", "equalsFrom": "facilityId"}
          },
          {
            "name": "productVariant",
            "entity": "ProductVariantModel",
            "match": {"field": "id", "equalsFrom": "resource"}
          }
        ],
        "searchConfig": {
          "primary": "projectFacility",
          "select": ["projectFacility", "productVariant", "stock"]
        }
      },
      "pages": [
        {
          "page": "warehouseDetails",
          "label": "APPONE_MANAGESTOCK_WAREHOUSE_SCREEN_HEADING",
          "order": 1,
          "type": "object",
          "description": "APPONE_MANAGESTOCK_WAREHOUSE_SCREEN_DESCRIPTION",
          "actionLabel": "APPONE_MANAGESTOCK_WAREHOUSE_ACTION_BUTTON_LABEL_1",
          "properties": [
            {
              "type": "integer",
              "label": "APPONE_MANAGESTOCK_WAREHOUSE_label_dateOfReceipt",
              "order": 1,
              "value": "",
              "format": "date",
              "hidden": false,
              "tooltip": "",
              "helpText": "",
              "infoText": "",
              "readOnly": true,
              "fieldName": "dateOfEntry",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": true,
              "includeInForm": true,
              "validations": [
                {
                  "type": "required",
                  "value": true,
                  "message":
                      "APPONE_MANAGESTOCK_WAREHOUSE_label_dateOfReceipt_mandatory_message"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": false
            },
            {
              "type": "string",
              "label": "APPONE_MANAGESTOCK_WAREHOUSE_label_administrativeArea",
              "order": 2,
              "value": "",
              "format": "locality",
              "hidden": false,
              "tooltip": "",
              "helpText": "",
              "infoText": "",
              "readOnly": false,
              "fieldName": "administrativeArea",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              "includeInForm": true,
              "validations": [
                {
                  "type": "required",
                  "value": true,
                  "message":
                      "APPONE_MANAGESTOCK_WAREHOUSE_label_administrativeArea_mandatory_message"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": false
            },
            {
              "type": "dynamic",
              "label": "APPONE_MANAGESTOCK_WAREHOUSE_label_facilityToWhich",
              "order": 3,
              "value": "",
              "format": "custom",
              "hidden": false,
              "tooltip": "",
              "helpText":
                  "MANAGESTOCK_WAREHOUSE_label_facilityToWhich_HELPTEXT_LABEL",
              "infoText": "",
              "readOnly": false,
              "fieldName": "facilityToWhich",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              "validations": [
                {
                  "type": "required",
                  "value": true,
                  "message":
                      "APPONE_MANAGESTOCK_WAREHOUSE_label_facilityToWhich_mandatory_message"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": false,
              "includeInForm": true,
              "enums": [],
            },
            {
              "type": "string",
              "enums": [],
              "visibilityCondition": {
                "expression": [
                  {
                    "condition":
                        "warehouseDetails.facilityToWhich==DELIVERY_TEAM"
                  }
                ]
              },
              "label": "APP_CONFIG_INVENTORY_warehouseDetails_teamCode_LABEL",
              "order": 4,
              "value": "",
              "format": "scanner",
              "hidden": false,
              "isMdms": false,
              "tooltip": "",
              "helpText": "",
              "infoText": "",
              "readOnly": false,
              "fieldName": "teamCode",
              "mandatory": false,
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              "includeInSummary": true,
              "includeInForm": true,
              "validations": [
                {
                  "type": "required",
                  "value": true,
                  "message":
                      "APPONE_MANAGESTOCK_WAREHOUSE_label_facilityToWhich_mandatory_message"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": false,
              "dropDownOptions": []
            },
          ],
          "navigateTo": {"name": "stockDetails", "type": "form"}
        },
        {
          "page": "stockDetails",
          "label": "APPONE_INVENTORY_STOCKDETAILS_SCREEN_HEADING",
          "order": 2,
          "type": "object",
          "format": null,
          "description": "APPONE_INVENTORY_STOCKDETAILS_SCREEN_DESCRIPTION",
          "actionLabel": "APPONE_INVENTORY_STOCKDETAILS_ACTION_BUTTON_LABEL",
          "properties": [
            {
              "type": "dynamic",
              "label": "APPONE_INVENTORY_PRODUCTDETAILS_LABEL",
              "order": 1,
              "value": "",
              "format": "custom",
              "hidden": false,
              "tooltip": "",
              "helpText": "",
              "infoText": "",
              "readOnly": false,
              "fieldName": "productdetail",
              "deleteFlag": false,
              "innerLabel": "",
              "schemaCode": "HCM.DELIVERY_COMMENT_OPTIONS_POPULATOR",
              "systemDate": false,
              "validations": [
                {
                  "type": "required",
                  "value": true,
                  "message": "INVENTORY_PRODUCTDETAILS_REQUIRED_ERROR_MESSAGE"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": true,
              "enums": []
            },
            {
              "type": "dynamic",
              "label": "APPONE_MANAGESTOCK_WAREHOUSE_label_facilityFromWhich",
              "order": 2,
              "value": "",
              "format": "custom",
              "hidden": false,
              "tooltip": "",
              "helpText":
                  "Select the facility from which the stock is being received",
              "infoText": "",
              "readOnly": false,
              "fieldName": "facilityFromWhich",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              "validations": [
                {
                  "type": "required",
                  "value": true,
                  "message":
                      "APPONE_MANAGESTOCK_WAREHOUSE_label_facilityToWhich_mandatory_message"
                },
                {
                  "type": "notEqualTo",
                  "value": "warehouseDetails.facilityToWhich",
                  "message": "Facility from and to must be different"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": false,
              "includeInForm": true,
              "schemaCode": "HCM.FACILITY_OPTIONS_POPULATOR"
            },
            {
              "type": "string",
              "visibilityCondition": {
                "expression": [
                  {"condition": "stockDetails.facilityFromWhich==DELIVERY_TEAM"}
                ]
              },
              "label": "APPONE_MANAGESTOCK_WAREHOUSE_label_deliveryTeamCode",
              "order": 4,
              "value": "",
              "format": "scanner",
              "hidden": false,
              "tooltip": "",
              "helpText": "Scan Team Code",
              "infoText": "",
              "readOnly": false,
              "fieldName": "deliveryTeam",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              "validations": [
                {
                  "type": "required",
                  "value": true,
                  "message":
                      "APPONE_MANAGESTOCK_WAREHOUSE_label_facilityFromWhich_mandatory_message"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": false,
              "enums": [],
            },
            {
              "type": "string",
              "label": "APPONE_INVENTORY_TRANSPORT_LABEL",
              "order": 3,
              "value": "",
              "format": "dropdown",
              "hidden": false,
              "tooltip": "",
              "helpText": "Select the type of transport used",
              "infoText": "",
              "readOnly": false,
              "fieldName": "transportType",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              // "validations": [
              //   {
              //     "type": "required",
              //     "value": true,
              //     "message": "Transport type is required"
              //   }
              // ],
              "errorMessage": "",
              "isMultiSelect": false,
              "enums": [
                {"code": "BUS", "name": "Bus"},
                {"code": "TRUCK", "name": "Truck"}
              ]
            },
            {
              "type": "string",
              "label": "APPONE_INVENTORY_VEHICLE_NUMBER_LABEL",
              "order": 4,
              "value": "",
              "format": "text",
              "hidden": false,
              "tooltip": "",
              "helpText": "Enter the vehicle number",
              "infoText": "",
              "readOnly": false,
              "fieldName": "vehicleNumber",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              // "validations": [
              //   {
              //     "type": "required",
              //     "value": true,
              //     "message": "Vehicle number is required"
              //   }
              // ],
              "errorMessage": "",
              "isMultiSelect": false,
              "enums": null
            },
          ],
          "value": null,
          "required": null,
          "hidden": null,
          "helpText": null,
          "innerLabel": null,
          "validations": null,
          "tooltip": null,
          "startDate": null,
          "endDate": null,
          "readOnly": null,
          "charCount": null,
          "systemDate": null,
          "isMultiSelect": null,
          "includeInForm": null,
          "includeInSummary": null,
          "autoEnable": null,
          "navigateTo": {"name": "stockProductDetails", "type": "form"}
        },
        {
          "page": "stockProductDetails",
          "label": "APPONE_INVENTORY_PRODUCTDETAILS_SCREEN_HEADING",
          "order": 3,
          "type": "object",
          "format": null,
          "description": "APPONE_INVENTORY_PRODUCTDETAILS_SCREEN_DESCRIPTION",
          "actionLabel":
              "APPONE_INVENTORY_PRODUCTDETAILS_ACTION_BUTTON_LABEL_1",
          "multiEntityConfig": {
            "sourcePageKey": "stockDetails",
            "sourceFieldKey": "productdetail"
          },
          "properties": [
            {
              "type": "string",
              "label": "APPONE_INVENTORY_WAYBILL_LABEL",
              "order": 1,
              "value": "",
              "format": "text",
              "hidden": false,
              "tooltip": "",
              "helpText": "",
              "infoText": "",
              "readOnly": false,
              "fieldName": "wayBillNumber",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              "validations": [
                {
                  "type": "required",
                  "value": false,
                  "message": "INVENTORY_WAYBILL_NUMBER_REQUIRED_ERROR_MESSAGE"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": false,
              "enums": null
            },
            {
              "type": "string",
              "label": "APPONE_INVENTORY_BATCH_NUMBER_LABEL",
              "order": 2,
              "value": "",
              "format": "text",
              "hidden": false,
              "tooltip": "",
              "helpText": "",
              "infoText": "",
              "readOnly": false,
              "fieldName": "batchNumber",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              "validations": [
                {
                  "type": "required",
                  "value": false,
                  "message": "INVENTORY_BATCH_NUMBER_REQUIRED_ERROR_MESSAGE"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": false,
              "enums": null
            },
            // {
            //   "type": "string",
            //   "label": "APPONE_INVENTORY_EXPIRY_DATE_LABEL",
            //   "order": 3,
            //   "value": "",
            //   "format": "date",
            //   "hidden": false,
            //   "tooltip": "",
            //   "helpText": "Select the expiry date",
            //   "infoText": "",
            //   "readOnly": false,
            //   "fieldName": "expiryDate",
            //   "deleteFlag": false,
            //   "innerLabel": "",
            //   "systemDate": false,
            //   "visibilityCondition": {},
            //   "validations": [
            //     {
            //       "type": "required",
            //       "value": true,
            //       "message": "Expiry date is required"
            //     }
            //   ],
            //   "errorMessage": "",
            //   "isMultiSelect": false,
            //   "enums": null
            // },
            {
              "type": "integer",
              "label": "APPONE_INVENTORY_QUANTITY_SENT_LABEL",
              "order": 4,
              "value": "",
              "format": "text",
              "hidden": false,
              "tooltip": "",
              "helpText": "",
              "infoText": "",
              "readOnly": false,
              "fieldName": "quantitySent",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              "validations": [
                {
                  "type": "required",
                  "value": true,
                  "message": "QUANTITY_SENT_REQUIRED_ERROR_MESSAGE"
                },
                {
                  "type": "min",
                  "value": 1,
                  "message": "QUANTITY_SENT_MIN_REQUIRED_ERROR_MESSAGE"
                },
                {
                  "type": "regex",
                  "value": r"^[0-9]+$",
                  "message": "QUANTITY_VALID_NUMBER_ERROR_MESSAGE"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": false,
              "enums": null,
              "visibilityCondition": {
                "expression": [
                  {
                    "condition": "navigation.stockEntryType == 'ISSUED'",
                    "type": "custom"
                  }
                ]
              }
            },
            {
              "type": "integer",
              "label": "APPONE_INVENTORY_QUANTITY_LOST_LABEL",
              "order": 4,
              "value": "",
              "format": "text",
              "hidden": false,
              "tooltip": "",
              "helpText": "",
              "infoText": "",
              "readOnly": false,
              "fieldName": "quantityLost",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              "validations": [
                {
                  "type": "required",
                  "value": true,
                  "message": "QUANTITY_LOST_REQUIRED_ERROR_MESSAGE"
                },
                {
                  "type": "min",
                  "value": 1,
                  "message": "QUANTITY_LOST_MIN_REQUIRED_ERROR_MESSAGE"
                },
                {
                  "type": "regex",
                  "value": r"^[0-9]+$",
                  "message": "QUANTITY_VALID_NUMBER_ERROR_MESSAGE"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": false,
              "enums": null,
              "visibilityCondition": {
                "expression": [
                  {
                    "condition": "navigation.stockEntryType == 'LOSS'",
                    "type": "custom"
                  }
                ]
              }
            },
            {
              "type": "integer",
              "label": "APPONE_INVENTORY_QUANTITY_DAMAGED_LABEL",
              "order": 4,
              "value": "",
              "format": "text",
              "hidden": false,
              "tooltip": "",
              "helpText": "",
              "infoText": "",
              "readOnly": false,
              "fieldName": "quantityDamaged",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              "validations": [
                {
                  "type": "required",
                  "value": true,
                  "message": "QUANTITY_DAMAGE_REQUIRED_ERROR_MESSAGE"
                },
                {
                  "type": "min",
                  "value": 1,
                  "message": "QUANTITY_DAMAGE_MIN_REQUIRED_ERROR_MESSAGE"
                },
                {
                  "type": "regex",
                  "value": r"^[0-9]+$",
                  "message": "QUANTITY_VALID_NUMBER_ERROR_MESSAGE"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": false,
              "enums": null,
              "visibilityCondition": {
                "expression": [
                  {
                    "condition": "navigation.stockEntryType == 'DAMAGED'",
                    "type": "custom"
                  }
                ]
              }
            },
            {
              "type": "integer",
              "label": "APPONE_INVENTORY_QUANTITY_RETURNED_LABEL",
              "order": 4,
              "value": "",
              "format": "text",
              "hidden": false,
              "tooltip": "",
              "helpText": "",
              "infoText": "",
              "readOnly": false,
              "fieldName": "quantityReturned",
              "deleteFlag": false,
              "innerLabel": "",
              "visibilityCondition": {
                "expression": [
                  {
                    "condition": "navigation.stockEntryType == 'RETURNED'",
                    "type": "custom"
                  }
                ]
              },
              "systemDate": false,
              "validations": [
                {
                  "type": "required",
                  "value": true,
                  "message": "QUANTITY_RETURN_REQUIRED_ERROR_MESSAGE"
                },
                {
                  "type": "min",
                  "value": 1,
                  "message": "QUANTITY_RETURN_MIN_REQUIRED_ERROR_MESSAGE"
                },
                {
                  "type": "regex",
                  "value": r"^[0-9]+$",
                  "message": "QUANTITY_VALID_NUMBER_ERROR_MESSAGE"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": false,
              "enums": null
            },
            {
              "type": "integer",
              "label": "APPONE_INVENTORY_QUANTITY_RECEIVED_LABEL",
              "order": 4,
              "value": "",
              "format": "text",
              "hidden": false,
              "tooltip": "",
              "helpText": "",
              "infoText": "",
              "readOnly": false,
              "fieldName": "quantityReceived",
              "deleteFlag": false,
              "innerLabel": "",
              "visibilityCondition": {
                "expression": [
                  {
                    "condition": "navigation.stockEntryType == 'RECEIPT'",
                    "type": "custom"
                  }
                ]
              },
              "systemDate": false,
              "validations": [
                {
                  "type": "required",
                  "value": true,
                  "message": "QUANTITY_RECEIVED_REQUIRED_ERROR_MESSAGE"
                },
                {
                  "type": "regex",
                  "value": r"^[0-9]+$",
                  "message": "QUANTITY_VALID_NUMBER_ERROR_MESSAGE"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": false,
              "enums": null
            },
            {
              "type": "string",
              "label": "APPONE_INVENTORY_COMMENT_LABEL",
              "order": 9,
              "value": "",
              "format": "textArea",
              "hidden": false,
              "tooltip": "",
              "helpText": "",
              "infoText": "",
              "readOnly": false,
              "fieldName": "comment",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              "visibilityCondition": {
                "expression": [
                  {
                    "condition":
                        "stockProductDetails.quantitySent!=stockProductDetails.quantityReceived"
                  }
                ]
              },
              "validations": [
                {
                  "type": "required",
                  "value": false,
                  "message": "QUANTITY_DIFFER_COMMENT_REQUIRED_ERROR_MASSAGE"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": false,
              "enums": null
            },
            {
              "type": "string",
              "label": "APPONE_MANAGESTOCK_WAREHOUSE_label_scanResource",
              "order": 10,
              "value": "",
              "format": "scanner",
              "validations": [
                {"type": "isGS1", "value": true, "message": ""}
              ],
              "hidden": false,
              "tooltip": "",
              "comparisonConfig": {
                "model": "stock",
                "extractKey": "scanResource",
                "extractFrom": "additionalFields",
                "filters": [
                  {
                    "key": "senderId",
                    "value": "{{navigation.facilityFromWhich}}",
                    "operation": "equals"
                  },
                  {
                    "key": "receiverId",
                    "value": "{{navigation.facilityToWhich}}",
                    "operation": "equals"
                  },
                  {
                    "key": "productVariantId",
                    "value": "{{navigation.currentEntityId}}",
                    "operation": "equals"
                  },
                  {
                    "key": "additionalFields.stockEntryType",
                    "value": "{{navigation.stockEntryType}}",
                    "operation": "equals"
                  }
                ],
                "errorMessage": "RESOURCES_ALREADY_SCANNED"
              },
              "helpText": "Scan Resource",
              "infoText": "",
              "readOnly": false,
              "fieldName": "scanResource",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              "errorMessage": "",
              "isMultiSelect": false,
              "enums": [],
            },
          ],
          "value": null,
          "required": null,
          "hidden": null,
          "helpText": null,
          "innerLabel": null,
          "validations": null,
          "tooltip": null,
          "startDate": null,
          "endDate": null,
          "readOnly": null,
          "charCount": null,
          "systemDate": null,
          "isMultiSelect": null,
          "includeInForm": null,
          "includeInSummary": null,
          "autoEnable": null,
          "navigateTo": {"name": "stock-acknowledgement", "type": "template"}
        },
      ],
      "onAction": [
        {
          "actionType": "FETCH_TRANSFORMER_CONFIG",
          "properties": {
            "configName": "stock",
            "data": [
              {
                "key": "stockEntryType",
                "value": "{{navigation.stockEntryType}}"
              },
              {
                "key": "transactionType",
                "value": "{{navigation.transactionType}}"
              },
              {"key": "primaryRole", "value": "{{navigation.primaryRole}}"},
              {"key": "secondaryRole", "value": "{{navigation.secondaryRole}}"},
              {
                "key": "senderPartyType",
                "value":
                    "{{fn:getSecondaryType(formData.stockDetails.facilityFromWhich)}}"
              },
              {
                "key": "secondaryType",
                "value":
                    "{{fn:getSecondaryType(formData.stockDetails.facilityFromWhich)}}"
              },
              {
                "key": "receiverPartyType",
                "value":
                    "{{fn:getSecondaryType(formData.warehouseDetails.facilityToWhich)}}"
              },
              {"key": "mrnNumber", "value": "{{navigation.mrnNumber}}"}
            ],
            "onError": [
              {
                "actionType": "SHOW_TOAST",
                "properties": {"message": "Failed to fetch config."}
              }
            ]
          }
        },
        {
          "actionType": "CREATE_EVENT",
          "properties": {
            "entity": "STOCK",
            "onError": [
              {
                "actionType": "SHOW_TOAST",
                "properties": {"message": "Failed to create stock."}
              }
            ]
          }
        },
        {
          "actionType": "UPDATE_STOCK_BALANCE",
          "properties": {
            "entity": "STOCK",
            "onError": [
              {
                "actionType": "SHOW_TOAST",
                "properties": {"message": "Failed to update stock balance."}
              }
            ]
          }
        },
        {
          "actionType": "NAVIGATION",
          "properties": {
            "type": "TEMPLATE",
            "name": "stockSuccess",
            "navigationMode": "popUntilAndPush",
            "popUntilPageName": "manageStock",
            "onError": [
              {
                "actionType": "SHOW_TOAST",
                "properties": {"message": "Navigation failed."}
              }
            ],
            "data": [
              {"key": "mrnNumber", "value": "{{navigation.mrnNumber}}"}
            ]
          }
        }
      ]
    },
    {
      "screenType": "FORM",
      "name": "RECORDLESSEXCESS",
      "project": "CMP-2025-08-04-004846",
      "version": 1,
      "disabled": false,
      "isSelected": true,
      "initActions": [
        {
          "actionType": "SEARCH_EVENT",
          "properties": {
            "type": "SEARCH_EVENT",
            "name": "projectFacility",
            "awaitResults": true,
            "skipAccumulatedFilters": true,
            "data": [
              {
                "key": "projectId",
                "value": "{{singleton.selectedProject.id}}",
                "operation": "equals"
              }
            ]
          }
        }
      ],
      "wrapperConfig": {
        "wrapperName": "InventoryWrapper",
        "groupByType": true,
        "rootEntity": "ProjectFacilityModel",
        "filters": [
          {
            "field": "additionalFields.fields.facilityLevel",
            "notEquals": "site"
          }
        ],
        "relations": [
          {
            "name": "facility",
            "entity": "FacilityModel",
            "match": {"field": "id", "equalsFrom": "facilityId"}
          },
          {
            "name": "productVariant",
            "entity": "ProductVariantModel",
            "match": {"field": "id", "equalsFrom": "resource"}
          }
        ],
        "searchConfig": {
          "primary": "projectFacility",
          "select": ["projectFacility", "productVariant", "stock"]
        }
      },
      "pages": [
        {
          "page": "warehouseDetails",
          "label": "APPONE_MANAGESTOCK_WAREHOUSE_SCREEN_HEADING",
          "order": 1,
          "type": "object",
          "description": "APPONE_MANAGESTOCK_WAREHOUSE_SCREEN_DESCRIPTION",
          "actionLabel": "APPONE_MANAGESTOCK_WAREHOUSE_ACTION_BUTTON_LABEL_1",
          "properties": [
            {
              "type": "integer",
              "label": "APPONE_MANAGESTOCK_WAREHOUSE_label_dateOfReceipt",
              "order": 1,
              "value": "",
              "format": "date",
              "hidden": false,
              "tooltip": "",
              "helpText": "Enter the date on which the stock was received",
              "infoText": "",
              "readOnly": true,
              "fieldName": "dateOfEntry",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": true,
              "includeInForm": true,
              "validations": [
                {
                  "type": "required",
                  "value": true,
                  "message":
                      "APPONE_MANAGESTOCK_WAREHOUSE_label_dateOfReceipt_mandatory_message"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": false
            },
            {
              "type": "string",
              "label": "APPONE_MANAGESTOCK_WAREHOUSE_label_administrativeArea",
              "order": 2,
              "value": "",
              "format": "locality",
              "hidden": false,
              "tooltip": "",
              "helpText": "Select the administrative area of the warehouse",
              "infoText": "",
              "readOnly": false,
              "fieldName": "administrativeArea",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              "includeInForm": true,
              "validations": [
                {
                  "type": "required",
                  "value": true,
                  "message":
                      "APPONE_MANAGESTOCK_WAREHOUSE_label_administrativeArea_mandatory_message"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": false
            },
            {
              "type": "dynamic",
              "label": "APPONE_MANAGESTOCK_WAREHOUSE_label_facilityToWhich",
              "order": 3,
              "value": "",
              "format": "custom",
              "hidden": false,
              "tooltip": "",
              "helpText":
                  "Select the facility to which the stock is being sent",
              "infoText": "",
              "readOnly": false,
              "fieldName": "facilityToWhich",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              "validations": [
                {
                  "type": "required",
                  "value": true,
                  "message":
                      "APPONE_MANAGESTOCK_WAREHOUSE_label_facilityToWhich_mandatory_message"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": false,
              "includeInForm": true,
              "enums": []
            },
            {
              "type": "string",
              "enums": [],
              "visibilityCondition": {
                "expression": [
                  {
                    "condition":
                        "warehouseDetails.facilityToWhich==DELIVERY_TEAM"
                  }
                ]
              },
              "label": "APP_CONFIG_INVENTORY_warehouseDetails_teamCode_LABEL",
              "order": 4,
              "value": "",
              "format": "scanner",
              "hidden": false,
              "isMdms": false,
              "tooltip": "",
              "helpText": "",
              "infoText": "",
              "readOnly": false,
              "fieldName": "teamCode",
              "mandatory": false,
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              "includeInSummary": true,
              "validations": [
                {
                  "type": "required",
                  "value": true,
                  "message":
                      "APPONE_MANAGESTOCK_WAREHOUSE_label_facilityToWhich_mandatory_message"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": false,
              "dropDownOptions": []
            }
          ],
          "navigateTo": {"name": "lessExcessDetails", "type": "form"}
        },
        {
          "page": "lessExcessDetails",
          "label": "INVENTORY_LESS_EXCESS_DETAILS_HEADING",
          "order": 2,
          "type": "object",
          "format": null,
          "description": "INVENTORY_LESS_EXCESS_DETAILS_DESCRIPTION",
          "actionLabel": "CORE_COMMON_SUBMIT",
          "properties": [
            {
              "type": "string",
              "label": "INVENTORY_WHAT_ARE_YOU_RECORDING_LABEL",
              "order": 1,
              "value": "",
              "format": "dropdown",
              "hidden": false,
              "tooltip": "",
              "helpText": "Select whether you are recording less or excess",
              "infoText": "",
              "readOnly": false,
              "fieldName": "recordType",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              "validations": [
                {
                  "type": "required",
                  "value": true,
                  "message": "INVENTORY_RECORD_TYPE_REQUIRED_MESSAGE"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": false,
              "enums": [
                {"code": "LESS", "name": "Less"},
                {"code": "EXCESS", "name": "Excess"}
              ]
            },
            {
              "type": "dynamic",
              "label": "APPONE_INVENTORY_PRODUCTDETAILS_LABEL",
              "order": 2,
              "value": "",
              "format": "custom",
              "hidden": false,
              "tooltip": "",
              "helpText": "Select the product variant",
              "infoText": "",
              "readOnly": false,
              "fieldName": "productVariant",
              "deleteFlag": false,
              "innerLabel": "",
              "schemaCode": "HCM.DELIVERY_COMMENT_OPTIONS_POPULATOR",
              "systemDate": false,
              "validations": [
                {
                  "type": "required",
                  "value": true,
                  "message": "INVENTORY_PRODUCT_VARIANT_REQUIRED_MESSAGE"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": false,
              "enums": []
            },
            {
              "type": "dynamic",
              "label": "APPONE_MANAGESTOCK_WAREHOUSE_label_facilityFromWhich",
              "order": 3,
              "value": "",
              "format": "custom",
              "hidden": false,
              "tooltip": "",
              "helpText":
                  "Select the facility from which the stock is being received",
              "infoText": "",
              "readOnly": false,
              "fieldName": "facilityFromWhich",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              "validations": [
                {
                  "type": "required",
                  "value": true,
                  "message":
                      "APPONE_MANAGESTOCK_WAREHOUSE_label_facilityToWhich_mandatory_message"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": false,
              "includeInForm": true,
              "schemaCode": "HCM.FACILITY_OPTIONS_POPULATOR"
            },
            {
              "type": "string",
              "visibilityCondition": {
                "expression": [
                  {
                    "condition":
                        "lessExcessDetails.facilityFromWhich==DELIVERY_TEAM"
                  }
                ]
              },
              "label": "APPONE_MANAGESTOCK_WAREHOUSE_label_deliveryTeamCode",
              "order": 4,
              "value": "",
              "format": "scanner",
              "hidden": false,
              "tooltip": "",
              "helpText": "Scan Team Code",
              "infoText": "",
              "readOnly": false,
              "fieldName": "deliveryTeam",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              "validations": [
                {
                  "type": "required",
                  "value": true,
                  "message":
                      "APPONE_MANAGESTOCK_WAREHOUSE_label_facilityFromWhich_mandatory_message"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": false,
              "enums": [],
            },
            {
              "type": "integer",
              "label": "INVENTORY_QUANTITY_LABEL",
              "order": 5,
              "value": "",
              "format": "text",
              "hidden": false,
              "tooltip": "",
              "helpText": "Enter the quantity",
              "infoText": "",
              "readOnly": false,
              "fieldName": "quantity",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              "validations": [
                {
                  "type": "required",
                  "value": true,
                  "message": "INVENTORY_QUANTITY_REQUIRED_MESSAGE"
                },
                {
                  "type": "regex",
                  "value": r"^[0-9]+$",
                  "message": "Please enter a valid number"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": false,
              "enums": null
            },
            {
              "type": "string",
              "label": "INVENTORY_REASON_FOR_LESS_EXCESS_LABEL",
              "order": 6,
              "value": "",
              "format": "text",
              "hidden": false,
              "tooltip": "",
              "helpText": "Enter the reason for less/excess",
              "infoText": "",
              "readOnly": false,
              "fieldName": "reasonForLessExcess",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              "validations": [
                {
                  "type": "required",
                  "value": true,
                  "message": "INVENTORY_REASON_REQUIRED_MESSAGE"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": false,
              "enums": null
            }
          ],
          "value": null,
          "required": null,
          "hidden": null,
          "helpText": null,
          "innerLabel": null,
          "validations": null,
          "tooltip": null,
          "startDate": null,
          "endDate": null,
          "readOnly": null,
          "charCount": null,
          "systemDate": null,
          "isMultiSelect": null,
          "includeInForm": null,
          "includeInSummary": null,
          "autoEnable": null,
          "navigateTo": {"name": "stock-acknowledgement", "type": "template"}
        }
      ],
      "onAction": [
        {
          "actionType": "FETCH_TRANSFORMER_CONFIG",
          "properties": {
            "configName": "stockLessExcess",
            "data": [
              {
                "key": "stockEntryType",
                "value": "{{formData.lessExcessDetails.recordType}}"
              },
              {"key": "mrnNumber", "value": "{{navigation.mrnNumber}}"}
            ],
            "onError": [
              {
                "actionType": "SHOW_TOAST",
                "properties": {"message": "Failed to fetch config."}
              }
            ]
          }
        },
        {
          "actionType": "CREATE_EVENT",
          "properties": {
            "entity": "STOCK",
            "onError": [
              {
                "actionType": "SHOW_TOAST",
                "properties": {"message": "Failed to create stock."}
              }
            ]
          }
        },
        {
          "actionType": "UPDATE_STOCK_BALANCE",
          "properties": {
            "entity": "STOCK",
            "onError": [
              {
                "actionType": "SHOW_TOAST",
                "properties": {"message": "Failed to update stock balance."}
              }
            ]
          }
        },
        {
          "actionType": "NAVIGATION",
          "properties": {
            "type": "TEMPLATE",
            "name": "stockSuccess",
            "navigationMode": "popUntilAndPush",
            "popUntilPageName": "manageStock",
            "onError": [
              {
                "actionType": "SHOW_TOAST",
                "properties": {"message": "Navigation failed."}
              }
            ],
            "data": [
              {"key": "mrnNumber", "value": "{{navigation.mrnNumber}}"}
            ]
          }
        }
      ]
    },
    {
      "screenType": "TEMPLATE",
      "name": "stockSuccess",
      "heading": "",
      "description": "",
      "body": [
        {
          "format": "panelCard",
          "label": "INVENTORY_STOCK_SUCCESS_LABEL",
          // Shown inside the green panel, under the label.
          "additionalDetails": [
            "INVENTORY_STOCK_SUCCESS_MRN_DESCRIPTION {{navigation.mrnNumber}}"
          ],
          "properties": {"type": "success"},
          "primaryAction": {
            "label": "INVENTORY_VIEW_TRANSACTION_LABEL",
            "onAction": [
              {
                "actionType": "NAVIGATION",
                "properties": {
                  "type": "TEMPLATE",
                  "name": "viewTransactionDetails",
                  "data": [
                    {
                      "key": "selectedStock",
                      "value": "{{navigation.mrnNumber}}"
                    },
                    {
                      "key": "clientReferenceId",
                      "value": "{{navigation.clientReferenceId}}"
                    }
                  ]
                }
              }
            ]
          },
          "secondaryAction": {
            "label": "INVENTORY_CREATE_NEW_TRANSACTION_LABEL",
            "onAction": [
              {
                "actionType": "NAVIGATION",
                "properties": {
                  "type": "TEMPLATE",
                  "name": "manageStock",
                  "navigationMode": "popUntilAndReplace",
                  "popUntilPageName": "manageStock",
                }
              }
            ]
          }
        }
      ]
    },
    {
      "screenType": "TEMPLATE",
      "name": "viewTransaction",
      "heading": "INVENTORY_VIEW_TRANSACTION_HEADING",
      "description": "INVENTORY_VIEW_TRANSACTION_DESCRIPTION",
      "header": [
        {
          "format": "backLink",
          "label": "CORE_COMMON_BACK",
          "onAction": [
            {"actionType": "BACK_NAVIGATION", "properties": {}}
          ]
        },
      ],
      "footer": [],
      "initActions": [
        {
          "actionType": "SEARCH_EVENT",
          "properties": {
            "type": "SEARCH_EVENT",
            "name": "stock",
            "data": [
              {
                "key": "clientCreatedBy",
                "value": "{{singleton.loggedInUserUuid}}",
                "operation": "equalsAny"
              },
              {
                "key": "referenceId",
                "value": "{{singleton.selectedProject.id}}",
                "operation": "equals"
              },
              {
                "key": "additionalFields",
                "value": "\"value\":\"REJECTED\"",
                "operation": "notContains"
              }
            ]
          }
        }
      ],
      "wrapperConfig": {
        "wrapperName": "ViewStockWrapper",
        "groupByType": true,
        "rootEntity": "StockModel",
        "groupBy": "additionalFields.fields.mrnNumber",
        "filters": [],
        "relations": [
          {"name": "stock", "entity": "StockModel"},
        ],
        "searchConfig": {
          "primary": "stock",
          "select": ["stock"],
          "orderBy": {"field": "clientCreatedTime", "order": "DESC"}
        }
      },
      "body": [
        {
          "format": "infoCard",
          "hidden": "{{fn:hasResults('StockModel')}} == true",
          "label": "INVENTORY_NO_TRANSACTIONS_LABEL",
          "description": "INVENTORY_NO_TRANSACTIONS_DESCRIPTION"
        },
        {
          "format": "listView",
          "hidden": "{{ context.stock.isEmpty }}",
          "fieldName": "listView",
          "dataSource": "StockModel",
          "child": {
            "format": "card",
            "children": [
              {
                "format": "row",
                "properties": {
                  "mainAxisAlignment": "spaceBetween",
                  "mainAxisSize": "max"
                },
                "children": [
                  {
                    "fieldName": "mrnTag",
                    "format": "tag",
                    "type": "template",
                    "label": "MRN {{item.groupKey}}"
                  },
                  {
                    "format": "textTemplate",
                    "value":
                        "{{fn:formatDate(item.items[0].dateOfEntry, 'date', dd MMM yyyy)}}"
                  }
                ]
              },
              {
                "format": "row",
                "properties": {
                  "mainAxisAlignment": "spaceBetween",
                  "mainAxisSize": "max"
                },
                "children": [
                  {
                    "format": "column",
                    "properties": {
                      "mainAxisAlignment": "spaceBetween",
                      "mainAxisSize": "min"
                    },
                    "children": [
                      {
                        "format": "textTemplate",
                        "value":
                            "{{fn:getFirstPagePartyLabel(item.items[0].additionalFields.fields)}}"
                      },
                      {
                        "format": "textTemplate",
                        "value":
                            "{{fn:getFirstPageParty(item.items[0].additionalFields.fields, item.items[0].senderId, item.items[0].receiverId)}}"
                      }
                    ]
                  },
                  {
                    "format": "actionPopup",
                    "label": "INVENTORY_VIEW_QR_LABEL",
                    // Quoted so a row with a null transactionType compares as
                    // a string instead of failing the parse (which
                    // ConditionalEvaluator reports as false, silently hiding
                    // the action).
                    "visible":
                        "'{{item.items[0].transactionType}}' == 'DISPATCHED'",
                    "properties": {
                      "type": "tertiary",
                      "size": "medium",
                      "mainAxisSize": "min",
                      "mainAxisAlignment": "start",
                      "popupConfig": {
                        "type": "default",
                        "title": "INVENTORY_QR_CODE_TITLE",
                        "titleIcon": "qr",
                        "showCloseButton": true,
                        "barrierDismissible": true,
                        "body": [
                          {
                            "format": "qr_view",
                            "data": "{{fn:stockToScanQr(item.items[0])}}",
                            "size": "medium",
                            "errorCorrectionLevel": "M",
                            "dataModuleColor": "black",
                            "backgroundColor": "white",
                            "padding": 16
                          }
                        ],
                        "footerActions": []
                      }
                    },
                    "suffixIcon": "qr"
                  }
                ]
              },
              {
                "format": "listView",
                "fieldName": "groupedItems",
                "dataSource": "item.items",
                "child": {
                  "format": "textTemplate",
                  "value":
                      "{{item.additionalFields.fields.sku}}: {{item.quantity}}"
                }
              },
              {
                "format": "button",
                "label": "INVENTORY_SELECT_TRANSACTION_LABEL",
                "properties": {
                  "type": "primary",
                  "size": "medium",
                  "mainAxisSize": "max",
                  "mainAxisAlignment": "center"
                },
                "onAction": [
                  {
                    "actionType": "NAVIGATION",
                    "properties": {
                      "type": "TEMPLATE",
                      "name": "viewTransactionDetails",
                      "navigationMode": "popUntilAndPush",
                      "popUntilPageName": "manageStock",
                      "data": [
                        {"key": "selectedStock", "value": "{{item.groupKey}}"},
                        {
                          "key": "clientReferenceId",
                          "value": "{{item.items[0].clientReferenceId}}"
                        }
                      ]
                    }
                  }
                ]
              },
            ]
          },
          "properties": {"spacing": "spacer4"},
        }
      ]
    },
    {
      "screenType": "TEMPLATE",
      "name": "viewTransactionDetails",
      "heading": "INVENTORY_STOCK_RECEIPT_DETAILS_HEADING",
      "description": "",
      "header": [
        {
          "format": "backLink",
          "label": "CORE_COMMON_BACK",
          "onAction": [
            {
              "actionType": "NAVIGATION",
              "properties": {"type": "TEMPLATE", "name": "manageStock"}
            }
          ]
        }
      ],
      "footer": [],
      "initActions": [
        {
          "actionType": "SEARCH_EVENT",
          "properties": {
            "type": "SEARCH_EVENT",
            "name": "stock",
            "data": [
              {
                "key": "additionalFields",
                "value": "{{navigation.selectedStock}}",
                "operation": "matches"
              }
            ]
          }
        }
      ],
      "wrapperConfig": {
        "wrapperName": "ViewStockDetailsWrapper",
        "groupByType": true,
        "rootEntity": "StockModel",
        "filters": [],
        "relations": [
          {
            "name": "stock",
            "entity": "StockModel",
          }
        ],
        "searchConfig": {
          "primary": "stock",
          "select": ["stock"],
        }
      },
      "body": [
        {
          "format": "listView",
          "fieldName": "stockItems",
          "dataSource": "StockModel",
          "child": {
            "format": "card",
            "children": [
              {
                "format": "labelPairList",
                "data": [
                  {
                    "key": "INVENTORY_RESOURCE_LABEL",
                    "value": "{{item.additionalFields.fields.sku}}"
                  },
                  {
                    "key": "INVENTORY_TRANSACTION_TYPE_LABEL",
                    "value": "{{item.transactionType}}"
                  },
                  {
                    "key": "INVENTORY_TRANSACTION_REASON_LABEL",
                    "value": "{{item.transactionReason}}"
                  },
                  {
                    "key":
                        "{{fn:getSecondPagePartyLabel(item.additionalFields.fields)}}",
                    "value":
                        "{{fn:getSecondPageParty(item.additionalFields.fields, item.senderId, item.receiverId)}}"
                  },
                  {
                    "key": "INVENTORY_MRN_NUMBER_LABEL",
                    "value": "{{item.additionalFields.fields.mrnNumber}}"
                  },
                  {
                    "key": "INVENTORY_WAYBILL_NUMBER_LABEL",
                    "value": "{{item.waybillNumber}}"
                  },
                  {
                    "key": "INVENTORY_BATCH_NUMBER_LABEL",
                    "value": "{{item.additionalFields.fields.batchNumber}}"
                  },
                  // {
                  //   "key": "INVENTORY_EXPIRY_LABEL",
                  //   "value":
                  //       "{{fn:formatDate(item.additionalFields.fields.expiryDate, 'date', dd MMM yyyy)}}"
                  // },
                  {
                    "key":
                        "{{fn:getQuantityLabel(item.additionalFields.fields.sku)}}",
                    "value": "{{item.quantity}}"
                  },
                  {
                    "key": "INVENTORY_COMMENTS_LABEL",
                    "value": "{{item.additionalFields.fields.comments}}"
                  }
                ]
              }
            ]
          },
          "properties": {"spacing": "spacer4"},
        }
      ]
    },
    {
      "screenType": "TEMPLATE",
      "name": "incomingTransactions",
      "heading": "INVENTORY_INCOMING_TRANSACTIONS_HEADING",
      "description": "INVENTORY_INCOMING_TRANSACTIONS_DESCRIPTION",
      "header": [
        {
          "format": "backLink",
          "label": "CORE_COMMON_BACK",
          "onAction": [
            {"actionType": "BACK_NAVIGATION", "properties": {}}
          ]
        }
      ],
      "footer": [
        {
          "format": "button",
          "label": "INVENTORY_SCAN_STOCK_RECEIPT_HEADING",
          "visible":
              "{{fn:hasRole('COMMUNITY_DISTRIBUTOR')}} == true || {{fn:hasRole('DISTRIBUTOR')}} == true",
          "prefixIcon": "QrCodeScanner",
          "properties": {
            "type": "primary",
            "size": "large",
            "mainAxisSize": "max",
            "mainAxisAlignment": "center"
          },
          "onAction": [
            {
              "actionType": "OPEN_SCANNER",
              "properties": {
                "scanType": "qr",
                "fieldName": "scannedQrPayload",
                "singleValue": true,
                "quantity": 1,
                "isGS1code": false,
                "parseJson": true,
                "onSuccess": [
                  {
                    "actionType": "NAVIGATION",
                    "properties": {
                      "type": "TEMPLATE",
                      "name": "stockScanConfirm",
                      "data": [
                        {
                          "key": "clientReferenceId",
                          "value": "{{clientReferenceId}}"
                        },
                        {"key": "senderId", "value": "{{senderId}}"},
                        {"key": "receiverId", "value": "{{receiverId}}"},
                        {"key": "boundaryCode", "value": "{{boundaryCode}}"},
                        {
                          "key": "productVariantId",
                          "value": "{{productVariantId}}"
                        },
                        {"key": "quantity", "value": "{{quantity}}"},
                        {"key": "waybillNumber", "value": "{{waybillNumber}}"},
                        {"key": "sku", "value": "{{sku}}"},
                        {"key": "batchNumber", "value": "{{batchNumber}}"},
                        {"key": "expiryDate", "value": "{{expiryDate}}"},
                        {"key": "comments", "value": "{{comments}}"}
                      ]
                    }
                  }
                ],
                "onError": [
                  {
                    "actionType": "SHOW_TOAST",
                    "properties": {
                      "message": "INVENTORY_SCAN_INVALID_QR",
                      "type": "error"
                    }
                  }
                ]
              }
            }
          ]
        }
      ],
      "initActions": [
        {
          "actionType": "SEARCH_EVENT",
          "properties": {
            "type": "SEARCH_EVENT",
            "name": "stock",
            "awaitResults": true,
            "data": [
              {
                "key": "receiverId",
                "value": "{{fn:getUserFacilityId()}}",
                "operation": "equals"
              },
              {
                "key": "productVariantId",
                "value": "{{fn:getProjectProductVariantIds()}}",
                "operation": "in"
              },
            ]
          }
        }
      ],
      "wrapperConfig": {
        "wrapperName": "IncomingStockWrapper",
        "groupByType": true,
        "rootEntity": "StockModel",
        "groupBy": "additionalFields.fields.mrnNumber",
        "filters": [
          {"field": "transactionType", "equals": "DISPATCHED"},
          {"field": "additionalFields.fields.status", "equals": "IN_TRANSIT"},
          {
            "entity": "StockModel",
            "condition": {"field": "transactionType", "equals": "RECEIVED"},
            "join": {
              "sourceField":
                  "additionalFields.fields.dispatchClientReferenceId",
              "targetField": "clientReferenceId"
            },
            "notExists": true
          }
        ],
        "relations": [
          {"name": "stock", "entity": "StockModel"}
        ],
        "searchConfig": {
          "primary": "stock",
          "select": ["stock"],
          "orderBy": {"field": "clientCreatedTime", "order": "DESC"}
        }
      },
      "body": [
        {
          "format": "infoCard",
          "hidden": "{{fn:hasResults('StockModel')}} == true",
          "label": "INVENTORY_NO_INCOMING_TRANSACTIONS_LABEL",
          "description": "INVENTORY_NO_INCOMING_TRANSACTIONS_DESCRIPTION"
        },
        {
          "format": "listView",
          "hidden": "{{fn:hasResults('StockModel')}} == false",
          "fieldName": "incomingList",
          "dataSource": "StockModel",
          "properties": {"spacing": "spacer4"},
          "child": {
            "format": "card",
            "children": [
              {
                "format": "row",
                "properties": {
                  "mainAxisAlignment": "spaceBetween",
                  "mainAxisSize": "max"
                },
                "children": [
                  {
                    "format": "tag",
                    "type": "",
                    "label": "MRN {{item.groupKey}}"
                  },
                  {
                    "format": "textTemplate",
                    "value":
                        "{{fn:formatDate(item.items[0].dateOfEntry, 'date', dd MMM yyyy)}}"
                  }
                ]
              },
              {
                "format": "row",
                "properties": {
                  "mainAxisAlignment": "spaceBetween",
                  "mainAxisSize": "max"
                },
                "children": [
                  {
                    "format": "column",
                    "properties": {
                      "mainAxisAlignment": "spaceBetween",
                      "mainAxisSize": "min"
                    },
                    "children": [
                      {
                        "format": "textTemplate",
                        "value": "APP_CONFIG_INVENTORY_SENDER_LABEL"
                      },
                      {
                        "format": "textTemplate",
                        "value":
                            "{{fn:getFacilityName(item.items[0].senderId)}}"
                      }
                    ]
                  },
                  {
                    "format": "textTemplate",
                    "value": "{{item.items[0].transactionType}}"
                  }
                ]
              },
              {
                "format": "listView",
                "fieldName": "groupedItems",
                "dataSource": "item.items",
                "child": {
                  "format": "textTemplate",
                  "value":
                      "{{item.additionalFields.fields.sku}}: {{item.quantity}}"
                }
              },
              {
                "format": "button",
                "label": "INVENTORY_SELECT_LABEL",
                "visible": "{{item.items[0].transactionType == 'DISPATCHED'}}",
                "properties": {
                  "type": "primary",
                  "size": "medium",
                  "mainAxisSize": "max",
                  "mainAxisAlignment": "center"
                },
                "onAction": [
                  {
                    "actionType": "NAVIGATION",
                    "properties": {
                      "type": "FORM",
                      "name": "stockReceiptDetails",
                      "data": [
                        {"key": "stockEntryType", "value": "RECEIPT"},
                        {"key": "transactionType", "value": "RECEIVED"},
                        {"key": "primaryRole", "value": "RECEIVER"},
                        {"key": "secondaryRole", "value": "SENDER"},
                        {
                          "key": "mrnNumber",
                          "value":
                              "{{item.items[0].additionalFields.fields.mrnNumber}}"
                        },
                        {"key": "isEdit", "value": "true"},
                        {"key": "prefillFromScan", "value": "true"},
                        {
                          "key": "senderFacilityId",
                          "value": "{{item.items[0].senderId}}"
                        },
                        {
                          "key": "quantity",
                          "value": "{{item.items[0].quantity}}"
                        },
                        {
                          "key": "wayBillNumber",
                          "value": "{{item.items[0].wayBillNumber}}"
                        },
                        {
                          "key": "productVariantId",
                          "value": "{{item.items[0].productVariantId}}"
                        },
                        {
                          "key": "sku",
                          "value":
                              "{{item.items[0].additionalFields.fields.sku}}"
                        },
                        {
                          "key": "batchNumber",
                          "value":
                              "{{item.items[0].additionalFields.fields.batchNumber}}"
                        },
                        {
                          "key": "comment",
                          "value":
                              "{{item.items[0].additionalFields.fields.comments}}"
                        },
                        {
                          "key": "clientReferenceId",
                          "value": "{{item.items[0].clientReferenceId}}"
                        }
                      ]
                    }
                  }
                ]
              }
            ]
          }
        }
      ]
    },
    {
      "screenType": "FORM",
      "name": "stockReceiptDetails",
      "heading": "INVENTORY_STOCK_RECEIPT_DETAILS_HEADING",
      "description": "",
      "version": 1,
      "header": [
        {
          "format": "backLink",
          "label": "CORE_COMMON_BACK",
          "onAction": [
            {"actionType": "BACK_NAVIGATION", "properties": {}}
          ]
        },
        {"format": "helpLink", "label": "CORE_COMMON_HELP"}
      ],
      "onAction": [
        {
          "actionType": "FETCH_TRANSFORMER_CONFIG",
          "properties": {
            "configName": "stockReceipt",
            "forceCreate": true,
            "data": [
              {"key": "stockEntryType", "value": "RECEIPT"},
              {"key": "transactionType", "value": "RECEIVED"},
              {"key": "primaryRole", "value": "RECEIVER"},
              {"key": "secondaryRole", "value": "SENDER"},
              {
                "key": "mrnNumber",
                "value": "{{fn:generateUniqueMaterialNoteNumber()}}"
              },
              {
                "key": "senderFacilityId",
                "value": "{{navigation.senderFacilityId}}"
              },
              {
                "key": "productVariantId",
                "value": "{{navigation.productVariantId}}"
              },
              {"key": "userFacilityId", "value": "{{fn:getUserFacilityId()}}"},
              {
                "key": "userFacilityType",
                "value": "{{fn:getUserFacilityType()}}"
              },
              {"key": "sku", "value": "{{navigation.sku}}"},
              {"key": "quantity", "value": "{{navigation.quantity}}"},
              {
                "key": "dispatchClientReferenceId",
                "value": "{{navigation.clientReferenceId}}"
              }
            ],
            "onError": [
              {
                "actionType": "SHOW_TOAST",
                "properties": {"message": "Failed to fetch config."}
              }
            ]
          }
        },
        {
          "actionType": "CREATE_EVENT",
          "properties": {
            "entity": "STOCK",
            "onError": [
              {
                "actionType": "SHOW_TOAST",
                "properties": {"message": "Failed to create receipt."}
              }
            ]
          }
        },
        {
          "actionType": "UPDATE_EVENT",
          "properties": {
            "source": "existingModels",
            "entity": "StockModel",
            "modify": [
              {
                "key": "StockModel.additionalFields.fields.status",
                "value": "ACCEPTED"
              },
              {
                "key": "StockModel.additionalFields.fields.mrnNumber",
                "value": "{{fn:generateUniqueMaterialNoteNumber()}}"
              }
            ]
          }
        },
        {
          "actionType": "UPDATE_STOCK_BALANCE",
          "properties": {
            "entity": "STOCK",
            "onError": [
              {
                "actionType": "SHOW_TOAST",
                "properties": {"message": "Failed to update stock balance."}
              }
            ]
          }
        },
        {
          "actionType": "NAVIGATION",
          "properties": {
            "type": "TEMPLATE",
            "name": "stock-acknowledgement",
            "navigationMode": "popUntilAndReplace",
            "popUntilPageName": "manageStock"
          }
        }
      ],
      "initActions": [
        {
          "actionType": "SEARCH_EVENT",
          "properties": {
            "type": "SEARCH_EVENT",
            "name": "stock",
            "awaitResults": true,
            "data": [
              {
                "key": "clientReferenceId",
                "value": "{{navigation.clientReferenceId}}",
                "operation": "equals"
              }
            ]
          }
        },
      ],
      "wrapperConfig": {
        "wrapperName": "StockReceiptDetailsWrapper",
        "groupByType": false,
        "rootEntity": "StockModel",
        "filters": [],
        "relations": [
          {"name": "stock", "entity": "StockModel"}
        ],
        "searchConfig": {
          "primary": "stock",
          "select": ["stock"]
        }
      },
      "pages": [
        {
          "page": "stockReceiptDetails",
          "label": "INVENTORY_STOCK_RECEIPT_DETAILS_HEADING",
          "order": 1,
          "type": "object",
          "description": "",
          "actionLabel": "INVENTORY_ACCEPT_STOCK_LABEL",
          "secondaryActionLabel": "INVENTORY_DECLINE_STOCK_LABEL",
          "showAlertPopUp": {
            "title": "INVENTORY_ACCEPT_CONFIRMATION_TITLE",
            "description": "INVENTORY_ACCEPT_CONFIRMATION_DESCRIPTION",
            "primaryActionLabel": "INVENTORY_ACCEPT_CONFIRM_ACTION",
            "secondaryActionLabel": "INVENTORY_ACCEPT_CANCEL_ACTION"
          },
          "properties": [
            {
              "type": "string",
              "label": "INVENTORY_RESOURCE_LABEL",
              "order": 1,
              "value": "{{sku}}",
              "format": "text",
              "fieldName": "resource",
              "displayOnly": true
            },
            {
              "type": "string",
              "label": "INVENTORY_MATERIAL_ISSUE_NUMBER_LABEL",
              "order": 2,
              "value": "{{mrnNumber}}",
              "format": "text",
              "fieldName": "materialIssueNumber",
              "displayOnly": true
            },
            {
              "type": "string",
              "label": "INVENTORY_RECEIVED_FROM_LABEL",
              "order": 3,
              "value": "{{senderFacilityId}}",
              "format": "text",
              "fieldName": "receivedFrom",
              "displayOnly": true
            },
            {
              "type": "string",
              "label": "INVENTORY_WAYBILL_NUMBER_LABEL",
              "order": 4,
              "value": "",
              "format": "text",
              "hidden": false,
              "tooltip": "",
              "helpText": "Enter waybill number",
              "infoText": "",
              "readOnly": false,
              "fieldName": "wayBillNumber",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              "visibilityCondition": {},
              "validations": [],
              "errorMessage": "",
              "isMultiSelect": false,
              "enums": null
            },
            {
              "type": "string",
              "label": "INVENTORY_BATCH_NUMBER_LABEL",
              "order": 5,
              "value": "",
              "format": "text",
              "hidden": false,
              "tooltip": "",
              "helpText": "Enter batch number",
              "infoText": "",
              "readOnly": false,
              "fieldName": "batchNumber",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              "visibilityCondition": {},
              "validations": [],
              "errorMessage": "",
              "isMultiSelect": false,
              "enums": null
            },
            {
              "type": "string",
              "label": "INVENTORY_EXPIRY_LABEL",
              "order": 6,
              "value": "",
              "format": "date",
              "hidden": false,
              "tooltip": "",
              "helpText": "Select the expiry date",
              "infoText": "",
              "readOnly": false,
              "fieldName": "expiryDate",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              "visibilityCondition": {},
              "errorMessage": "",
              "isMultiSelect": false,
              "enums": null
            },
            {
              "type": "integer",
              "label": "INVENTORY_QUANTITY_SENT_BY_WAREHOUSE_LABEL",
              "order": 7,
              "value": "",
              "format": "text",
              "hidden": false,
              "tooltip": "",
              "helpText": "Enter the quantity of blisters sent by warehouse",
              "infoText": "",
              "readOnly": true,
              "fieldName": "quantity",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              "visibilityCondition": {},
              "validations": [
                {
                  "type": "required",
                  "value": true,
                  "message": "Quantity is required"
                },
                {
                  "type": "regex",
                  "value": r"^[0-9]+$",
                  "message": "Please enter a valid number"
                }
              ],
              "errorMessage": "",
              "isMultiSelect": false,
              "enums": null
            },
            {
              "type": "string",
              "label": "INVENTORY_COMMENTS_LABEL",
              "order": 8,
              "value": "",
              "format": "textArea",
              "hidden": false,
              "tooltip": "",
              "helpText": "Add any comments",
              "infoText": "",
              "readOnly": false,
              "fieldName": "comment",
              "deleteFlag": false,
              "innerLabel": "",
              "systemDate": false,
              "visibilityCondition": {},
              "validations": [
                {"type": "required", "value": false, "message": ""}
              ],
              "errorMessage": "",
              "isMultiSelect": false,
              "enums": null
            }
          ]
        }
      ]
    },
    {
      "name": "stock-acknowledgement",
      "screenType": "TEMPLATE",
      "heading": "",
      "description": "",
      "header": [],
      "footer": [],
      "initActions": [],
      "body": [
        {
          "type": "template",
          "format": "panelCard",
          "label": "INVENTORY_STOCK_ACCEPT_SUCCESS_HEADING",
          "heading": "INVENTORY_STOCK_ACCEPT_SUCCESS_HEADING",
          "description": "INVENTORY_STOCK_ACCEPT_SUCCESS_DESCRIPTION",
          "fieldName": "stockAcknowledgement",
          "mandatory": true,
          "properties": {"type": "success"},
          "primaryAction": {
            "type": "template",
            "format": "button",
            "label": "INVENTORY_STOCK_ACCEPT_SUCCESS_GO_BACK_BUTTON",
            "fieldName": "GoToManageStock",
            "hidden": false,
            "mandatory": true,
            "properties": {"type": "primary"},
            "onAction": [
              {
                "actionType": "NAVIGATION",
                "properties": {
                  "type": "TEMPLATE",
                  "name": "manageStock",
                  "navigationMode": "popAndPush"
                }
              }
            ]
          }
        }
      ]
    }
  ]
};
