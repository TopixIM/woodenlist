
{}
  :about "|Machine-generated snapshot. Do not edit directly — changes will be overwritten. Use `calcit query` to inspect and `calcit edit`/`calcit tree` to modify. Run `calcit docs agents --contract` before mutations; use `--full` for first orientation or changed contract digest. Manual edits must follow format and schema conventions, then run `calcit edit format`."
  :package |app
  :entries $ {}
    :default $ {} (:description |) (:init-fn 'app.client/main!) (:mode :js) (:reload-fn 'app.client/reload!) (:target :browser)
      :feature-policy $ {}
      :modules $ [] |respo.calcit/ |recollect/ |respo-ui.calcit/ |ws-edn.calcit/ |cumulo-util.calcit/ |respo-message.calcit/ |cumulo-reel.calcit/ |respo-feather.calcit/ |alerts.calcit/ |respo-markdown.calcit/
      :type-slots $ {} $ :dispatch-op 'app.schema/UiOp
    :server $ {} (:description |) (:init-fn 'app.server/main!) (:mode :native) (:reload-fn 'app.server/reload!) (:target :native)
      :feature-policy $ {}
      :modules $ [] |recollect/ |cumulo-util.calcit/ |cumulo-reel.calcit/ |calcit-wss/ |calcit.std/
      :type-slots $ {} $ :dispatch-op 'app.schema/UiOp
  :files $ {}
    'app.client $ %{} 'FileEntry
      :defs $ {}
        '*states $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *states
            {} $ :states $ assert-type
              {} $ :cursor $ []
              , respo.schema/StateValue
          :examples $ []
          :schema $ quote $ Ref (Map Tag respo.schema/StateValue)
        '*store $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *store (app.schema/ConnectionState :initial)
          :examples $ []
          :schema $ quote $ Ref schema/ClientStore
        'connect! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn connect! ()
            let
                location $ js-ffi.browser/location-host
                query $ js-ffi.shared/search-params-create $ .-search location
                host $ .unwrap-or (js-ffi.shared/search-params-get query |host) (.-hostname location)
                port $ .unwrap-or (js-ffi.shared/search-params-get query |port)
                  str $ :port config/site
                opened $ fn (event) (simulate-login!) &unit
                closed $ fn (event)
                  reset! *store $ app.schema/ConnectionState :offline
                  render-app!
                  js/console.error "|Lost connection!"
                  , &unit
              ws-edn.client/ws-connect-typed!
                if config/dev? (str |ws:// host |: port) |wss://wood.topix.im/ws
                ws-edn.client/ClientConfig :retry-base-ms None :retry-max-ms None :retry-jitter None :heartbeat-timeout-ms None :class-mapper $ {}
                ws-edn.client/ClientCallbacks :on-open (Some opened) :on-close (Some closed) :on-error None :on-data $ Some on-server-data
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'dispatch! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn dispatch! (op)
            when
              and config/dev? $ match op
                (:states _ _) false
                _ true
              js/console.log |Dispatch op
            match op
              (:states cursor s)
                do
                  reset! *states $ update-states @*states cursor s
                  render-app!
              (:effect/connect) (connect!)
              _ $ ws-send! $ schema/ui-op-to-wire op
            , &unit
          :examples $ []
          :schema $ quote $ Fn schema/UiOp (-> Unit) (:features :io :js-ffi :state)
        'main! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn main! ()
            println "|Running mode:" $ if config/dev? |dev |release
            if config/dev? $ calcit.js/load-console-formatter!
            render-app!
            connect!
            on-page-touch $ fn ()
              match @*store
                (app.schema/ConnectionState connection)
                  match connection
                    (:offline) (connect!)
                    (:initial) &unit
                (app.schema/ClientSnapshot _) &unit
              , &unit
            println "|App started!"
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'mount-target $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn mount-target ()
            .unwrap $ respo.ffi.browser/query-selector |.app
          :examples $ []
          :schema $ quote $ Fn (-> respo.dom/DomElement) (:features :js-ffi)
        'on-server-data $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn on-server-data (data)
            match data
              (:list items)
                if
                  = 1 $ .len items
                  match
                    .unwrap $ .get items 0
                    (:tag kind)
                      if (= kind |effect/pong) &unit $ raise |Expected-a-server-message-enum
                    _ $ raise |Expected-a-server-message-enum
                  if
                    = 2 $ .len items
                    match
                      .unwrap $ .get items 0
                      (:tag kind)
                        if (= kind |patch)
                          match
                            .unwrap $ .get items 1
                            (:list raw-changes)
                              match (edn->twig-changes raw-changes)
                                (:err detail) (js/console.error "|Invalid changes:" detail)
                                (:ok changes)
                                  do
                                    when config/dev? $ js/console.log |Changes changes
                                    let
                                        previous $ match @*store
                                          (app.schema/ConnectionState _) (recollect.edn-diff/TwigVal :nil)
                                          (app.schema/ClientSnapshot snapshot) (:wire snapshot)
                                      match (try-patch-twig-val previous changes)
                                        (:err err)
                                          js/console.error "|Patch failed:" $ twig-patch-error-message err
                                        (:ok next-twig)
                                          let
                                              wire $ schema/twig-val->tag-map next-twig
                                            reset! *store $ app.schema/ClientSnapshot :wire next-twig :view $ app.schema/decode-client-view wire
                                            render-app!
                            _ $ raise |Expected-a-server-message-enum
                          raise |Expected-a-server-message-enum
                      _ $ raise |Expected-a-server-message-enum
                    raise |Expected-a-server-message-enum
              _ $ raise |Expected-a-server-message-enum
            , &unit
          :examples $ []
          :schema $ quote $ Fn EdnValue (-> Unit) (:features :io :js-ffi :state)
        'reload! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn reload! ()
            let
                show-hud! $ js-cast hud! $ Fn String (JsNullish String) (-> Unit) (:features :js-ffi)
              if
                or
                  .some? $ js-nullish->option client-errors
                  .some? $ js-nullish->option server-errors
                show-hud! |error $ str client-errors &newline server-errors
                do (show-hud! |inactive nil) (clear-cache!) (render-app!) (println "|Code updated.")
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'render-app! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn render-app! ()
            render! (mount-target)
              comp-container
                .unwrap-or (get @*states :states)
                  assert-type ({}) respo.schema/StateValue
                , @*store
              , dispatch!
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'simulate-login! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn simulate-login! ()
            match
              js-ffi.browser/storage-get $ :storage-key config/site
              (:some raw)
                do (println "|Found storage.")
                  match (edn:parse raw)
                    (:ok edn)
                      dispatch! $ schema/UiOp :user/log-in $ schema/edn->data-value edn
                    (:err _) &unit
              (:none) (println "|Found no storage.")
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.client
          :require
            respo.core :refer $ render! clear-cache! realize-ssr!
            respo.cursor :refer $ update-states
            app.comp.container :refer $ comp-container
            app.schema :as schema
            app.config :as config
            ws-edn.client :refer $ ws-connect! ws-send!
            cumulo-util.core :refer $ on-page-touch visibility-heartbeat
            |bottom-tip :default hud!
            |./calcit.build-errors.mjs :default client-errors
            |../js-out/calcit.build-errors.mjs :default server-errors
            recollect.edn-diff :refer $ edn->twig-changes try-patch-twig-val twig-patch-error-message
    'app.comp.container $ %{} 'FileEntry
      :defs $ {}
        'comp-container $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-container (states store)
            match store
              (app.schema/ConnectionState connection)
                match connection
                  (:initial)
                    div ({}) (comp-offline :initial)
                  (:offline)
                    div ({}) (comp-offline :offline)
              (app.schema/ClientSnapshot snapshot)
                let
                    view $ :view snapshot
                    wire $ :wire snapshot
                  div
                    {} $ :class-name $ str-spaced css/global css/fullscreen css/column
                    comp-sidebar (:router view) (:logged-in? view) (:numbers view)
                    div
                      {} (:class-name css/flex)
                        :style $ {} (:overflow :auto) (:height |100%)
                      div
                        {} $ :style $ {} (:margin "|0 auto") (:max-width 800) (:height |100%) (:overflow :auto)
                        if (:logged-in? view)
                          match (:router view)
                            (:some router)
                              match router
                                (:profile users)
                                  assert-type
                                    comp-profile (:user-name view) users
                                    , respo.schema/ChildNode
                                (:home tasks)
                                  assert-type
                                    comp-home (>> states :home) tasks
                                    , respo.schema/ChildNode
                                (:pending tasks)
                                  assert-type
                                    comp-pending (>> states :pending) tasks
                                    , respo.schema/ChildNode
                                (:done done-view)
                                  assert-type
                                    comp-done-tasks (>> states :done) done-view
                                    , respo.schema/ChildNode
                                (:unknown _name raw)
                                  assert-type
                                    <> $ str raw
                                    , respo.schema/ChildNode
                            (:none)
                              assert-type (<> |) respo.schema/ChildNode
                          assert-type
                            comp-login $ >> states :login
                            , respo.schema/ChildNode
                    comp-messages (:messages view) ({})
                      fn (info d!)
                        hint-fn $ Fn (Map Tag respo-message.schema/MessageField)
                          Fn *dispatch-op $ -> Unit
                          -> Unit
                        d! $ app.schema/UiOp :session/remove-message info
                        , &unit
                    comp-status-color $ :color view
                    if dev?
                      Some $ comp-inspect |Store wire style-debugger
                      , None
                    if dev?
                      Some $ comp-reel (:reel-length view)
                        {} $ :bottom 24
                      , None
          :examples $ []
          :schema $ quote $ Fn respo.schema/StateValue app.schema/ClientStore (-> respo.schema/Component) (:features :io :state)
        'comp-offline $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-offline (state)
            div
              {}
                :class-name $ str-spaced css/global css/fullscreen css/column-dispersive
                :style $ {} $ :background-color (:theme config/site)
              div $ {} $ :style
                {} $ :height 0
              div $ {} $ :style
                {}
                  :background-image $ str "|url(" (:icon config/site) "|)"
                  :width 128
                  :height 128
                  :background-size :contain
              div
                {}
                  :style $ {} (:cursor :pointer) (:line-height |32px)
                  :on-click $ fn (e d!)
                    hint-fn $ Fn respo.schema/RespoEvent
                      Fn *dispatch-op $ -> Unit
                      -> Unit
                    d! $ app.schema/UiOp :effect/connect
                    , &unit
                <>
                  if (= state :offline) "|Socket broken, click to retry" |Loading...
                  {} (:font-family ui/font-fancy) (:font-size 24)
          :examples $ []
          :schema $ quote $ Fn Tag (-> respo.schema/Component)
        'comp-status-color $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-status-color (color)
            div $ {} (:class-name css-status-color)
              :style $ match color
                (:some value)
                  {} $ :background-color value
                (:none) ({})
          :examples $ []
          :schema $ quote $ Fn (Option String) (-> respo.schema/Component)
        'css-status-color $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstyle css-status-color
            {} $ |$0 $ {} (:height 16) (:width 16) (:position :absolute) (:border-radius |8px) (:top 8) (:right 8) (:transition-duration |300ms)
          :examples $ []
          :schema $ quote String
        'style-body $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def style-body
            {} $ :padding "|8px 16px"
          :examples $ []
          :schema $ quote $ Map Tag String
        'style-debugger $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def style-debugger
            {} (:bottom 8) (:right 8) (:max-width |100%) (:margin 0)
          :examples $ []
          :schema $ quote $ Map Tag respo.schema/CssValue
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.container
          :require
            hsl.core :refer $ hsl
            respo-ui.core :as ui
            respo-ui.css :as css
            respo.core :refer $ defcomp <> div span >> button
            respo.css :refer $ defstyle
            respo.comp.inspect :refer $ comp-inspect
            respo.comp.space :refer $ =<
            app.comp.sidebar :refer $ comp-sidebar
            app.comp.profile :refer $ comp-profile
            app.comp.login :refer $ comp-login
            respo-message.comp.messages :refer $ comp-messages
            cumulo-reel.comp.reel :refer $ comp-reel
            app.comp.home :refer $ comp-home
            app.comp.pending :refer $ comp-pending
            app.comp.done-tasks :refer $ comp-done-tasks
            app.config :refer $ dev?
            app.config :as config
    'app.comp.done-tasks $ %{} 'FileEntry
      :defs $ {}
        'DayjsHost $ %{} 'CodeEntry (:doc |)
          :code $ quote $ deftrait DayjsHost
            .format $ Fn app.comp.done-tasks/DayjsHost String $ -> String
          :examples $ []
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'comp-done-task $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-done-task (states task editing?)
            let
                remove-plugin $ use-confirm-with (>> states :remove)
                  {}
                    :style $ {} (:cursor :pointer) (:margin-right 16)
                    :text "|Remove record forever?"
                  fn (cursor payload) (app.schema/UiOp :states cursor payload)
              div
                {} (:class-name css/row)
                  :style $ {} (:margin "|8px 0") (:align-items :center)
                span $ {} (:class-name css-done-content)
                  :inner-text $ :text task
                if editing?
                  Some $ comp-icon :trash
                    &{} :font-size 14 :color (hsl 0 0 50) :cursor :pointer
                    fn (e d!)
                      hint-fn $ Fn respo.schema/RespoEvent
                        Fn *dispatch-op (-> Unit) (:features :io :state)
                        -> Unit
                        :features :io :js-ffi :state
                      .show remove-plugin d! $ fn ()
                        hint-fn $ Fn $ -> Unit
                        d! $ app.schema/UiOp :task/remove-done $ :id task
                        , &unit
                      , &unit
                  , None
                if editing?
                  Some $ div
                    {}
                      :style $ {} $ :cursor :pointer
                      :on-click $ fn (e d!)
                        hint-fn $ Fn respo.schema/RespoEvent
                          Fn *dispatch-op $ -> Unit
                          -> Unit
                          :features :js-ffi
                        d! $ app.schema/UiOp :task/move-task $ {}
                          :id $ :id task
                          :from :done-tasks
                          :to :working-tasks
                        , &unit
                    comp-i :repeat 14 $ hsl 0 0 50
                  , None
                .render remove-plugin
          :examples $ []
          :schema $ quote $ Fn respo.schema/States app.schema/Task Bool (-> respo.schema/Component) (:features :io :js-ffi :state)
        'comp-done-tasks $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-done-tasks (states view)
            let
                cursor $ match (get states :cursor)
                  (:some c)
                    decode-map-as c $ List app.schema/StateKey
                  (:none)
                    assert-type ([]) (List app.schema/StateKey)
                state $ match (get states :data)
                  (:some raw) (app.schema/read-done-tasks-state raw)
                  (:none) (app.schema/DoneTasksState :editing? false)
                day-cursor $ :cursor view
                months $ :months view
                tasks $ :tasks view
              div
                {}
                  :class-name $ str-spaced css/flex css/row
                  :style $ {} (:padding "|16px 8px") (:overflow :auto) (:height |100%)
                list->
                  {} (:class-name css/font-fancy)
                    :style $ {} (:overflow :auto) (:width 80) (:flex-shrink 0)
                  -> months
                    sort $ fn (x y) (&compare y x)
                    map $ fn (year-month)
                      [] year-month $ div
                        {}
                          :style $ if (= day-cursor year-month)
                            {} (:cursor :pointer) (:padding "|0 8px")
                              :background-color $ hsl 0 0 94
                            {} (:cursor :pointer) (:padding "|0 8px")
                          :class-name |item
                          :on-click $ fn (e d!)
                            hint-fn $ Fn respo.schema/RespoEvent
                              Fn *dispatch-op $ -> Unit
                              -> Unit
                              :features :js-ffi
                            d! $ app.schema/UiOp :router/change $ {} (:name :done) (:data year-month)
                            , &unit
                        <> year-month
                space-x 8
                div
                  {}
                    :class-name $ str-spaced css/flex css/column
                    :style $ {} (:overflow :auto) (:height |100%) (:padding-bottom 120)
                  div ({})
                    <>
                      str "|Done Tasks(" (.len tasks) "|)"
                      {} (:font-size 24) (:font-family ui/font-fancy) (:font-weight 100)
                    space-x 16
                    if (:editing? state)
                      a $ {} (:class-name css/link) (:inner-text |Done)
                        :on-click $ fn (e d!)
                          hint-fn $ Fn respo.schema/RespoEvent
                            Fn *dispatch-op $ -> Unit
                            -> Unit
                            :features :js-ffi
                          d! $ app.schema/UiOp :states cursor $ app.schema/done-tasks-state->value
                            assoc state :editing? $ not $ :editing? state
                          , &unit
                      a $ {} (:class-name css/link) (:inner-text |Edit)
                        :on-click $ fn (e d!)
                          hint-fn $ Fn respo.schema/RespoEvent
                            Fn *dispatch-op $ -> Unit
                            -> Unit
                            :features :js-ffi
                          d! $ app.schema/UiOp :states cursor $ app.schema/done-tasks-state->value
                            assoc state :editing? $ not $ :editing? state
                          , &unit
                  let
                      tasks-by-time $ group-by
                        map-list-kv tasks $ fn (id task) task
                        fn (task)
                          format-day $ :time task
                    list-> ({})
                      ->
                        map-list-kv tasks-by-time $ fn (date items) date
                        sort $ fn (a b) (&compare b a)
                        map $ fn (date)
                          let
                              tasks $ .unwrap $ get tasks-by-time date
                            [] date $ div ({})
                              div
                                {} (:class-name css/font-fancy)
                                  :style $ {} (:font-size 16) (:font-weight 100) (:margin-top 16) (:line-height |24px)
                                <> date
                              list-> ({})
                                -> tasks
                                  .sort-by $ fn (task)
                                    negate $ :time task
                                  map $ fn (task)
                                    [] (:id task)
                                      comp-done-task
                                        >> states $ :id task
                                        , task $ :editing? state
                ; if
                  pos? $ count router-data
                  div ({})
                    button
                      {} (:class-name css/button)
                        :on-click $ fn (e d!) (d! :task/clear-done nil)
                      <> |Clear
                space-y 240
          :examples $ []
          :schema $ quote $ Fn respo.schema/States app.schema/DoneTasksView (-> respo.schema/Component) (:features :io :js-ffi :state)
        'css-done-content $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstyle css-done-content
            {} $ |$0 $ {}
              :background-color $ hsl 0 0 94
              :padding "|0 8px"
              :height 32
              :line-height |32px
              :margin-right 16
              :display :inline-block
              :overflow :auto
              :white-space :nowrap
          :examples $ []
          :schema $ quote String
        'format-day $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn format-day (time)
            let
                make-dayjs $ js-cast dayjs $ Fn Number (-> app.comp.done-tasks/DayjsHost) (:features :js-ffi)
                value $ make-dayjs time
              .format value |DD
          :examples $ []
          :schema $ quote $ Fn Number (-> String) (:features :js-ffi)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.done-tasks
          :require
            respo-ui.core :refer $ hsl
            respo-ui.core :as ui
            respo-ui.css :as css
            respo.core :refer $ defcomp <> div span button list-> >> input a pre
            respo.css :refer $ defstyle
            respo.comp.inspect :refer $ comp-inspect
            respo.comp.space :refer $ space-x space-y
            respo.util.list :refer $ map-val
            feather.core :refer $ comp-i comp-icon
            respo-alerts.core :refer $ use-confirm-with
            |dayjs :default dayjs
    'app.comp.home $ %{} 'FileEntry
      :defs $ {}
        'MenuPayload $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defenum MenuPayload (:item app.schema/StateKey String) (:close)
          :examples $ []
          :schema $ quote EnumDef
        'RegExpHost $ %{} 'CodeEntry (:doc |)
          :code $ quote $ deftrait RegExpHost
            .test $ Fn app.comp.home/RegExpHost String $ -> Bool
          :examples $ []
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'RegExpMatchHost $ %{} 'CodeEntry (:doc |)
          :code $ quote $ deftrait RegExpMatchHost (:0 'String)
          :examples $ []
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'StringMatchHost $ %{} 'CodeEntry (:doc |)
          :code $ quote $ deftrait StringMatchHost
            .match $ Fn app.comp.home/StringMatchHost app.comp.home/RegExpHost $ -> (JsNullish app.comp.home/RegExpMatchHost)
          :examples $ []
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'comp-home $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-home (states tasks)
            let
                task-positions $ app.schema/working-task-positions tasks
                create-plugin $ use-prompt-with (>> states :create)
                  {} (:text "|New task:") (:initial |)
                  fn (cursor payload) (app.schema/UiOp :states cursor payload)
              div
                {} (:class-name css/flex)
                  :style $ {} (:padding 16) (:overflow :auto)
                div ({})
                  <>
                    str "|Working(" (.len task-positions) "|)"
                    {} (:font-size 24) (:font-family ui/font-fancy) (:font-weight 100)
                  space-x 16
                  comp-icon :plus
                    &{} :font-size 14 :color (hsl 0 0 50) :cursor :ponter
                    fn (e d!)
                      hint-fn $ Fn respo.schema/RespoEvent
                        Fn *dispatch-op (-> Unit) (:features :io :state)
                        -> Unit
                        :features :io :js-ffi :state
                      .show create-plugin d! $ fn (result)
                        hint-fn $ Fn String $ -> Unit
                        when
                          not $ .blank? result
                          d! $ app.schema/UiOp :task/create result
                        , &unit
                      , &unit
                if (empty? task-positions)
                  Some $ div
                    {} $ :class-name css/row-parted
                    button $ {} (:class-name css/button) (:inner-text |Add)
                      :on-click $ fn (e d!)
                        hint-fn $ Fn respo.schema/RespoEvent
                          Fn *dispatch-op $ -> Unit
                          -> Unit
                          :features :js-ffi
                        .show create-plugin d! $ fn (result)
                          hint-fn $ Fn String $ -> Unit
                          when
                            not $ .blank? result
                            d! $ app.schema/UiOp :task/create result
                          , &unit
                        , &unit
                  , None
                list->
                  {} $ :style $ {} (:position :relative)
                    :height $ + 8 $ * 48 (.len task-positions)
                  map task-positions $ fn (position)
                    let
                        task $ :task position
                      [] (:id task)
                        comp-task
                          >> states $ :id task
                          , task $ :index position
                .render create-plugin
          :examples $ []
          :schema $ quote $ Fn respo.schema/States (Map String app.schema/Task) (-> respo.schema/Component) (:features :io :js-ffi :state)
        'comp-task $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-task (states task idx)
            let
                cursor $ match (get states :cursor)
                  (:some c)
                    decode-map-as c $ List app.schema/StateKey
                  (:none)
                    assert-type ([]) (List app.schema/StateKey)
                state $ match (get states :data)
                  (:some raw)
                    app.schema/read-task-card-state raw $ :text task
                  (:none)
                    app.schema/TaskCardState :show-menu? false :show-editor? false :task-draft $ :text task
                remove-plugin $ use-confirm-with (>> states :remove)
                  {} $ :text "|Sure to remove?"
                  fn (cursor payload) (app.schema/UiOp :states cursor payload)
                update-plugin $ use-prompt-with (>> states :update)
                  {} (:text "|Edit task:")
                    :initial $ :text task
                    :button-text |Edit
                  fn (cursor payload) (app.schema/UiOp :states cursor payload)
              div
                {}
                  :class-name $ str-spaced css/row css-item
                  :style $ let
                      top $ + 8 $ * idx 48
                    if
                      or (:show-menu? state) (:show-editor? state)
                      assert-type
                        {} (:top top)
                          :outline $ str "|2px solid " $ hsl 240 80 86
                        Map Tag respo.schema/CssEntryValue
                      assert-type
                        {} $ :top top
                        Map Tag respo.schema/CssEntryValue
                  :on-click $ fn (e d!)
                    hint-fn $ Fn respo.schema/RespoEvent
                      Fn *dispatch-op $ -> Unit
                      -> Unit
                      :features :js-ffi
                    d! $ app.schema/UiOp :states cursor $ app.schema/task-card-state->value (assoc state :show-menu? true)
                    , &unit
                  :draggable true
                  :on $ {} $ :dragend
                    fn (e d!)
                      hint-fn $ Fn respo.schema/RespoEvent
                        Fn *dispatch-op $ -> Unit
                        -> Unit
                        :features :js-ffi
                      d! $ app.schema/UiOp :task/touch-working $ :id task
                      , &unit
                <> (:text task)
                  decode-map-as
                    merge ui/expand $ {} (:text-overflow :ellipsis) (:overflow :hidden) (:max-width |100%)
                    Map Tag respo.schema/CssValue
                space-x 32
                comp-modal-menu
                  {} (:title |Operations)
                    :style $ {} $ :line-height |24px
                    :items $ &list:concat
                      if
                        .test http-pattern $ :text task
                        [] $ {} (:value :open) (:display "|Open Link")
                        []
                      []
                        {} (:value :finish) (:display |Finish)
                        {} (:value :edit) (:display |Edit)
                        {} (:value :postpone) (:display |Postpone)
                        {} (:value :touch) (:display |Up)
                        {} (:value :remove) (:display |Remove)
                  :show-menu? state
                  fn (d!)
                    hint-fn $ Fn
                      Fn *dispatch-op $ -> Unit
                      -> Unit
                    d! $ app.schema/UiOp :states cursor $ app.schema/task-card-state->value (assoc state :show-menu? false)
                    , &unit
                  fn (item d!)
                    hint-fn $ Fn (JsNullish respo-alerts.schema/MenuItem)
                      Fn *dispatch-op $ -> Unit
                      -> Unit
                      :features :js-ffi
                    let
                        new-state $ assoc state :show-menu? false
                      match (menu-selection item)
                        :finish $ do
                          d! $ app.schema/UiOp :task/move-task $ {}
                            :id $ :id task
                            :from :working-tasks
                            :to :done-tasks
                          d! $ app.schema/UiOp :states cursor $ app.schema/task-card-state->value new-state
                        :postpone $ do
                          d! $ app.schema/UiOp :task/move-task $ {}
                            :id $ :id task
                            :from :working-tasks
                            :to :pending-tasks
                          d! $ app.schema/UiOp :states cursor $ app.schema/task-card-state->value new-state
                        :edit $ do
                          d! $ app.schema/UiOp :states cursor $ app.schema/task-card-state->value new-state
                          .show update-plugin d! $ fn (text)
                            hint-fn $ Fn String $ -> Unit
                            d! $ app.schema/UiOp :task/update-text $ {}
                              :id $ :id task
                              :text text
                              :group :working-tasks
                              :time $ unix-time-ms
                            , &unit
                        :remove $ do
                          d! $ app.schema/UiOp :states cursor $ app.schema/task-card-state->value new-state
                          .show remove-plugin d! $ fn ()
                            hint-fn $ Fn $ -> Unit
                            d! $ app.schema/UiOp :task/remove-working $ :id task
                            , &unit
                        :touch $ do
                          d! $ app.schema/UiOp :task/touch-working $ :id task
                          d! $ app.schema/UiOp :states cursor $ app.schema/task-card-state->value new-state
                        :open $ do
                          js/window.open $ first-match (:text task) url-pattern
                          d! $ app.schema/UiOp :states cursor $ app.schema/task-card-state->value new-state
                        :close $ d! $ app.schema/UiOp :states cursor (app.schema/task-card-state->value new-state)
                        _ nil
                    , &unit
                .render remove-plugin
                .render update-plugin
          :examples $ []
          :schema $ quote $ Fn respo.schema/States app.schema/Task Number (-> respo.schema/Component) (:features :io :js-ffi :state)
        'css-item $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstyle css-item
            {} $ |$0 $ {} (:line-height |32px) (:margin "|8px 0px") (:position :absolute) (:width |100%) (:transition-duration |300ms) (:white-space :nowrap) (:line-height |32px) (:height |32px) (:max-width 480)
              :background-color $ hsl 0 0 94
              :padding "|0 8px"
          :examples $ []
          :schema $ quote String
        'first-match $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn first-match (text pattern)
            let
                typed-text $ unsafe-coerce text 'app.comp.home/StringMatchHost
                result $ .match typed-text pattern
              match (js-nullish->option result)
                (:some matched) (.-0 matched)
                (:none) |
          :examples $ []
          :schema $ quote $ Fn String RegExpHost (-> String) (:features :js-ffi)
        'http-pattern $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def http-pattern (make-regexp |https?://)
          :examples $ []
          :schema $ quote RegExpHost
        'make-regexp $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn make-regexp (pattern)
            js-cast (calcit.js/new js/RegExp pattern) 'app.comp.home/RegExpHost
          :examples $ []
          :schema $ quote $ Fn String (-> RegExpHost) (:features :js-ffi)
        'menu-selection $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn menu-selection (item)
            if (enum? item)
              match item
                (:item value _)
                  match (try-decode-map-as value Tag)
                    (:ok tag) tag
                    (:err _) :unselected
                _ :close
              , :close
          :examples $ []
          :schema $ quote $ Fn Input (-> Tag) (:generics Input) (:open :decode)
          :tests $ [] $ %{} 'TestEntry (:name |modal-menu-payload)
            :code $ quote $ do
              assert= :finish $ menu-selection $ MenuPayload :item :finish |Finish
              assert= :unselected $ menu-selection $ MenuPayload :item |not-a-tag |Other
              assert= :close $ menu-selection $ MenuPayload :close
            :tags $ #{} :unit
        'url-pattern $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def url-pattern (make-regexp |https?://\S+)
          :examples $ []
          :schema $ quote RegExpHost
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.home
          :require
            respo-ui.core :refer $ hsl
            respo-ui.core :as ui
            respo-ui.css :as css
            respo.core :refer $ defcomp <> div span button input >> list->
            respo.comp.inspect :refer $ comp-inspect
            respo.comp.space :refer $ space-x
            respo.css :refer $ defstyle
            feather.core :refer $ comp-icon
            respo-alerts.core :refer $ use-confirm-with use-prompt-with comp-modal-menu
            cumulo-util.core :refer $ delay!
    'app.comp.login $ %{} 'FileEntry
      :defs $ {}
        'comp-login $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-login (states)
            let
                cursor $ match (get states :cursor)
                  (:some c)
                    decode-map-as c $ List app.schema/StateKey
                  (:none)
                    assert-type ([]) (List schema/StateKey)
                state $ match (get states :data)
                  (:some raw) (app.schema/read-login-state raw)
                  (:none) (app.schema/LoginState :username | :password |)
              div
                {} $ :class-name $ str-spaced css/flex css/center
                div ({})
                  comp-md-block "|Woodenlist is an online Todolist built by [@jiyinyiyong](https://github.com/jiyinyiyong) based on [Cumulo](http://cumulo.org/) solution.\nFind out more on [GitHub](https://github.com/TopixIM/woodenlist).\n\nCaution! It's an toy app. Don't trust my database!" $ {} $ :css "|.md-p {margin: 20px 0; line-height: 1.6em;}"
                space-y 40
                div ({})
                  div ({})
                    div ({})
                      input $ {} (:placeholder |Username) (:class-name css/input)
                        :value $ :username state
                        :on-input $ fn (e d!)
                          hint-fn $ Fn respo.schema/RespoEvent
                            Fn *dispatch-op $ -> Unit
                            -> Unit
                          d! $ app.schema/UiOp :states cursor $ app.schema/login-state->value
                            assoc state :username $ respo.core/event-value e
                          , &unit
                    space-y 8
                    div ({})
                      input $ {} (:placeholder |Password) (:class-name css/input)
                        :value $ :password state
                        :on-input $ fn (e d!)
                          hint-fn $ Fn respo.schema/RespoEvent
                            Fn *dispatch-op $ -> Unit
                            -> Unit
                          d! $ app.schema/UiOp :states cursor $ app.schema/login-state->value
                            assoc state :password $ respo.core/event-value e
                          , &unit
                        :type |password
                  space-y 8
                  div
                    {} $ :style $ {} (:text-align :right)
                    span $ {} (:inner-text "|Sign up") (:class-name css/link)
                      :on-click $ on-submit (:username state) (:password state) true
                    space-x 8
                    span $ {} (:inner-text "|Log in") (:class-name css/link)
                      :on-click $ on-submit (:username state) (:password state) false
          :examples $ []
          :schema $ quote $ Fn respo.schema/States (-> respo.schema/Component) (:features :state)
        'on-submit $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn on-submit (username password signup?)
            fn (e dispatch!)
              hint-fn $ Fn respo.schema/RespoEvent
                Fn *dispatch-op $ -> Unit
                -> Unit
                :features :js-ffi
              if signup?
                dispatch! $ app.schema/UiOp :user/sign-up $ [] username password
                dispatch! $ app.schema/UiOp :user/log-in $ [] username password
              js-ffi.browser/storage-set! (:storage-key config/site)
                format-cirru-edn $ [] username password
              , &unit
          :examples $ []
          :schema $ quote $ Fn String String Bool
            -> $ Fn respo.schema/RespoEvent
              Fn *dispatch-op $ -> Unit
              -> Unit
              :features :js-ffi
            :features :js-ffi
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.login
          :require
            respo.core :refer $ defcomp <> div input button span
            respo.comp.space :refer $ space-x space-y
            respo.comp.inspect :refer $ comp-inspect
            respo-ui.css :as css
            respo.css :refer $ defstyle
            respo-ui.core :as ui
            app.schema :as schema
            app.config :as config
            app.style :as style
            respo-md.comp.md :refer $ comp-md comp-md-block
    'app.comp.pending $ %{} 'FileEntry
      :defs $ {}
        'comp-pending $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-pending (states tasks)
            let
                task-keys $ ->
                  map-list-kv tasks $ fn (key task) key
                  .sort-by $ fn (key)
                    negate $ :time $ .unwrap (get tasks key)
              div
                {} (:class-name css/flex)
                  :style $ {} (:padding 16) (:overflow :auto)
                div
                  {} (:class-name css/font-fancy)
                    :style $ {} (:font-size 24) (:font-weight 100)
                  <> $ str "|Pending Tasks(" (.len tasks) "|)"
                list->
                  {} $ :style $ {} (:width |100%)
                  map task-keys $ fn (key)
                    let
                        task $ .unwrap $ get tasks key
                      [] key $ comp-task
                        >> states $ :id task
                        , task
          :examples $ []
          :schema $ quote $ Fn respo.schema/States (Map String app.schema/Task) (-> respo.schema/Component) (:features :io :js-ffi :state)
        'comp-task $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-task (states task)
            let
                update-plugin $ use-prompt-with (>> states :update)
                  {} (:text "|Update task:")
                    :initial $ :text task
                  fn (cursor payload) (app.schema/UiOp :states cursor payload)
              div
                {} (:class-name css/row)
                  :style $ {} (:margin "|8px 0") (:align-items :center) (:max-width 480) (:width |100%)
                div
                  {} (:class-name css/flex)
                    :style $ {} (:padding "|0 8px")
                      :background-color $ hsl 0 0 96
                      :overflow :auto
                  span $ {}
                    :inner-text $ :text task
                    :style $ {} (:display :block) (:height 32) (:line-height |32px) (:overflow :auto) (:white-space :nowrap)
                    :on-click $ fn (e d!)
                      hint-fn $ Fn respo.schema/RespoEvent
                        Fn *dispatch-op $ -> Unit
                        -> Unit
                        :features :js-ffi
                      .show update-plugin d! $ fn (result)
                        hint-fn $ Fn String $ -> Unit
                        d! $ app.schema/UiOp :task/update-text $ {}
                          :id $ :id task
                          :text result
                          :group :pending-tasks
                          :time $ unix-time-ms
                        , &unit
                      , &unit
                space-x 16
                div
                  {}
                    :style $ {} $ :cursor :pointer
                    :on-click $ fn (e d!)
                      hint-fn $ Fn respo.schema/RespoEvent
                        Fn *dispatch-op $ -> Unit
                        -> Unit
                        :features :js-ffi
                      d! $ app.schema/UiOp :task/move-task $ {}
                        :id $ :id task
                        :from :pending-tasks
                        :to :working-tasks
                      , &unit
                  comp-i :corner-up-left 14 $ hsl 0 0 50
                ; div
                  {}
                    :style $ {} $ :cursor :pointer
                    :on-click $ action-> :task/move-task $ {}
                      :id $ :id task
                      :from :pending-tasks
                      :to :done-tasks
                  comp-i :check 14 $ hsl 0 0 50
                .render update-plugin
          :examples $ []
          :schema $ quote $ Fn respo.schema/States app.schema/Task (-> respo.schema/Component) (:features :io :js-ffi :state)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.pending
          :require
            respo-ui.core :refer $ hsl
            respo-ui.core :as ui
            respo-ui.css :as css
            respo.core :refer $ defcomp <> div span >> button list-> input
            respo.css :refer $ defstyle
            respo.comp.inspect :refer $ comp-inspect
            respo.comp.space :refer $ space-x
            respo.util.list :refer $ map-val
            respo-alerts.core :refer $ use-prompt-with comp-modal-menu
            feather.core :refer $ comp-i
    'app.comp.profile $ %{} 'FileEntry
      :defs $ {}
        'comp-profile $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-profile (display-name members)
            div
              {} (:class-name css/flex)
                :style $ {} $ :padding 16
              div
                {} (:class-name css/font-fancy)
                  :style $ {} (:font-size 32) (:font-weight 100)
                <> $ str "|Hello! " $ match display-name
                  (:some value) value
                  (:none) (str nil)
              space-y 16
              div
                {} $ :class-name css/row
                <> |Members:
                space-x 8
                list->
                  {} $ :class-name css/row
                  map-list-kv members $ fn (id username)
                    [] id $ div
                      {} $ :class-name css-member-label
                      <> username
              space-y 48
              div ({})
                button
                  {} (:class-name css/button)
                    :on-click $ fn (e dispatch!)
                      hint-fn $ Fn respo.schema/RespoEvent
                        Fn *dispatch-op $ -> Unit
                        -> Unit
                        :features :js-ffi
                      js-ffi.browser/location-replace! $ str
                        .-origin $ js-ffi.browser/location-host
                        , |?time= $ unix-time-ms
                  <> |Refresh
                space-x 8
                button
                  {} (:class-name css/button)
                    :style $ {} (:color :red) (:border-color :red)
                    :on-click $ fn (e dispatch!)
                      hint-fn $ Fn respo.schema/RespoEvent
                        Fn *dispatch-op $ -> Unit
                        -> Unit
                        :features :js-ffi
                      dispatch! $ app.schema/UiOp :user/log-out
                      js-ffi.browser/storage-remove! $ :storage-key config/site
                      , &unit
                  <> "|Log out"
          :examples $ []
          :schema $ quote $ Fn (Option String) (Map Number String) (-> respo.schema/Component) (:features :io :js-ffi)
        'css-member-label $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstyle css-member-label
            {} $ |$0 $ {} (:padding "|0 8px")
              :border $ str "|1px solid " $ hsl 0 0 80
              :border-radius |16px
              :margin "|0 4px"
          :examples $ []
          :schema $ quote String
        'style-trigger $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def style-trigger
            {} (:font-size 14) (:cursor :pointer)
              :background-color $ hsl 200 100 84
              :color :white
              :padding "|0 8px"
          :examples $ []
          :schema $ quote $ Map Tag respo.schema/CssValue
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.profile
          :require
            respo-ui.core :refer $ hsl
            app.schema :as schema
            app.config :as config
            respo.css :refer $ defstyle
            respo-ui.css :as css
            respo-ui.core :as ui
            respo.core :refer $ defcomp list-> <> span button div a
            respo.comp.space :refer $ space-x space-y
            app.style :as style
    'app.comp.sidebar $ %{} 'FileEntry
      :defs $ {}
        'comp-sidebar $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-sidebar (router logged-in? numbers)
            div
              {} $ :style $ {} (:flex-shrink 0)
                :border-bottom $ str "|1px solid " $ hsl 0 0 90
                :background-color $ :theme config/site
              div
                {}
                  :class-name $ str-spaced css/row-parted css/font-fancy
                  :style $ {} (:font-size 24) (:padding "|8 8px") (:max-width 800) (:margin :auto)
                div
                  {} $ :class-name css/row
                  div
                    {}
                      :class-name $ str-spaced css/row css-entry
                      :on-click $ fn (e d!)
                        hint-fn $ Fn respo.schema/RespoEvent
                          Fn *dispatch-op $ -> Unit
                          -> Unit
                        d! $ app.schema/UiOp :router/change $ {} (:name :home)
                        , &unit
                      :style $ if (app.schema/view-route-selected? router :home)
                        {} $ :color :white
                        {}
                    div
                      {} $ :class-name css-icon
                      comp-i :home 14 |white
                    <>
                      match numbers
                        (:some counts)
                          str $ :working counts
                        (:none) |
                      , style-count
                  div
                    {}
                      :on-click $ fn (e d!)
                        hint-fn $ Fn respo.schema/RespoEvent
                          Fn *dispatch-op $ -> Unit
                          -> Unit
                        d! $ app.schema/UiOp :router/change $ {} (:name :pending)
                        , &unit
                      :class-name $ str-spaced css/row css-entry
                      :style $ if (app.schema/view-route-selected? router :pending)
                        {} $ :color :white
                        {}
                    div
                      {} $ :class-name css-icon
                      comp-i :clock 14 |white
                    <>
                      match numbers
                        (:some counts)
                          str $ :pending counts
                        (:none) |
                      , style-count
                  div
                    {}
                      :on-click $ fn (e d!)
                        hint-fn $ Fn respo.schema/RespoEvent
                          Fn *dispatch-op $ -> Unit
                          -> Unit
                        d! $ app.schema/UiOp :router/change $ {} (:name :done)
                        , &unit
                      :class-name $ str-spaced css/row css-entry
                      :style $ if (app.schema/view-route-selected? router :done)
                        {} $ :color :white
                        {}
                    div
                      {} $ :class-name css-icon
                      comp-i :package 14 |white
                    <>
                      match numbers
                        (:some counts)
                          str $ :done counts
                        (:none) |
                      , style-count
                div
                  {} $ :class-name css/column
                  div
                    {}
                      :class-name $ str-spaced css/row css-entry
                      :style $ if (app.schema/view-route-selected? router :profile)
                        {} $ :color :white
                        {}
                      :on-click $ fn (e d!)
                        hint-fn $ Fn respo.schema/RespoEvent
                          Fn *dispatch-op $ -> Unit
                          -> Unit
                        d! $ app.schema/UiOp :router/change $ {} (:name :profile)
                        , &unit
                    div
                      {} $ :class-name css-icon
                      if logged-in? (comp-i :user 14 |white) (comp-i :log-in 14 |white)
                    <>
                      match numbers
                        (:some counts)
                          str $ :sessions counts
                        (:none) |
                      , style-count
          :examples $ []
          :schema $ quote $ Fn (Option app.schema/ViewRouter) Bool (Option app.schema/ViewNumbers) (-> respo.schema/Component)
        'css-entry $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstyle css-entry
            {} $ |$0 $ {} (:cursor :pointer)
              :color $ hsl 0 0 80
              :align-items :center
              :height 40
              :margin-right 24
          :examples $ []
          :schema $ quote String
        'css-icon $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstyle css-icon
            {} $ |$0 $ merge ui/center
              {} $ :width 24
          :examples $ []
          :schema $ quote String
        'style-count $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def style-count
            decode-map-as
              merge ui/center $ {} (:min-width 20) (:font-size 14)
              Map Tag respo.schema/CssValue
          :examples $ []
          :schema $ quote $ Map Tag respo.schema/CssValue
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.sidebar
          :require
            respo-ui.core :refer $ hsl
            respo-ui.core :as ui
            respo-ui.css :as css
            respo.css :refer $ defstyle
            respo.core :refer $ defcomp <> span div
            feather.core :refer $ comp-i
            app.config :as config
    'app.config $ %{} 'FileEntry
      :defs $ {}
        'SiteConfig $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct SiteConfig (:port Number) (:title String) (:icon String) (:server-folder String) (:theme String) (:storage-key String) (:storage-file String)
          :examples $ []
          :schema $ quote StructDef
        'dev? $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def dev?
            = |dev $ .unwrap-or (get-env |mode) |release
          :examples $ []
          :schema $ quote Bool
        'site $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def site
            SiteConfig :port 11000 :title |Woodenlist :icon |http://cdn.tiye.me/logo/woodenlist.png :server-folder |tiye.me:servers/woodenlist :theme |#4DB386 :storage-key |woodenlist-storage :storage-file |woodenlist.cirru
          :examples $ []
          :schema $ quote SiteConfig
          :tests $ [] $ %{} 'TestEntry (:name |preserve-seven-original-site-values)
            :code $ quote $ do
              assert= 11000 $ :port site
              assert= |Woodenlist $ :title site
              assert= |http://cdn.tiye.me/logo/woodenlist.png $ :icon site
              assert= |tiye.me:servers/woodenlist $ :server-folder site
              assert= |#4DB386 $ :theme site
              assert= |woodenlist-storage $ :storage-key site
              assert= |woodenlist.cirru $ :storage-file site
            :tags $ #{} :unit
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.config
    'app.schema $ %{} 'FileEntry
      :defs $ {}
        'ClientSnapshot $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct ClientSnapshot (:wire recollect.edn-diff/TwigVal) (:view app.schema/ClientView)
          :examples $ []
          :schema $ quote StructDef
        'ClientStore $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defunion ClientStore app.schema/ConnectionState app.schema/ClientSnapshot
          :examples $ []
          :schema $ quote UnionDef
        'ClientView $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct ClientView (:logged-in? Bool) (:reel-length Number)
            :user-name $ Option String
            :router $ Option app.schema/ViewRouter
            :numbers $ Option app.schema/ViewNumbers
            :color $ Option String
            :messages $ Map String app.schema/DataValue
          :examples $ []
          :schema $ quote StructDef
        'ConnectionState $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defenum ConnectionState (:initial) (:offline)
          :examples $ []
          :schema $ quote EnumDef
        'Credentials $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct Credentials (:username String) (:password String)
          :examples $ []
          :schema $ quote StructDef
        'DataValue $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defunion DataValue Bool Number String Tag (Option Unit) (List app.schema/DataValue) (Map app.schema/DataValue app.schema/DataValue)
          :examples $ []
          :schema $ quote UnionDef
        'Database $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct Database
            :users $ Map String app.schema/User
            :sessions $ Map Number app.schema/Session
            :extra $ Map Tag app.schema/DataValue
          :examples $ []
          :schema $ quote StructDef
        'DoneTasksState $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct DoneTasksState (:editing? Bool)
          :examples $ []
          :schema $ quote StructDef
        'DoneTasksView $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct DoneTasksView (:cursor String)
            :months $ List String
            :tasks $ Map String app.schema/Task
          :examples $ []
          :schema $ quote StructDef
        'EditTask $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct EditTask (:id String) (:group app.schema/TaskGroup) (:text String) (:time Number)
          :examples $ []
          :schema $ quote StructDef
        'LoginState $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct LoginState (:username String) (:password String)
          :examples $ []
          :schema $ quote StructDef
        'MoveTask $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct MoveTask (:id String) (:from app.schema/TaskGroup) (:to app.schema/TaskGroup)
          :examples $ []
          :schema $ quote StructDef
        'ServerEffect $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defenum ServerEffect (:persist) (:ping)
          :examples $ []
          :schema $ quote EnumDef
        'ServerInput $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defunion ServerInput app.schema/ServerOp app.schema/ServerEffect
          :examples $ []
          :schema $ quote UnionDef
        'ServerOp $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defenum ServerOp (:session/connect) (:session/disconnect) (:session/remove-message String) (:user/log-in app.schema/Credentials) (:user/sign-up app.schema/Credentials) (:user/log-out)
            :router/change $ Map Tag app.schema/DataValue
            :task/create String
            :task/move-task app.schema/MoveTask
            :task/update-text app.schema/EditTask
            :task/remove-working String
            :task/remove-done String
            :task/clear-done
            :task/touch-working String
            :reel/reset
            :reel/merge
          :examples $ []
          :schema $ quote EnumDef
        'Session $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct Session (:id Number)
            :user-id $ Option String
            :nickname $ Option String
            :router $ Map Tag app.schema/DataValue
            :messages $ Map String app.schema/DataValue
            :extra $ Map Tag app.schema/DataValue
          :examples $ []
          :schema $ quote StructDef
        'StateKey $ %{} 'CodeEntry
          :doc "|Respo state coordinates retain distinct tag, text and numeric keys."
          :code $ quote $ defunion StateKey Tag String Number
          :examples $ []
          :schema $ quote UnionDef
        'Task $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct Task (:id String) (:text String) (:time Number)
            :mode $ Option Tag
            :extra $ Map Tag app.schema/DataValue
          :examples $ []
          :schema $ quote StructDef
        'TaskCardState $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct TaskCardState (:show-menu? Bool) (:show-editor? Bool) (:task-draft String)
          :examples $ []
          :schema $ quote StructDef
        'TaskGroup $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defenum TaskGroup (:working) (:pending) (:done)
          :examples $ []
          :schema $ quote EnumDef
        'TaskPosition $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct TaskPosition (:index Number) (:task app.schema/Task)
          :examples $ []
          :schema $ quote StructDef
        'TaskWireValue $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defunion TaskWireValue String Tag Number
          :examples $ []
        'UiOp $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defenum UiOp
            :states (List app.schema/StateKey) respo.schema/StateValue
            :effect/connect
            :session/remove-message $ Map Tag respo-message.schema/MessageField
            :router/change $ Map Tag app.schema/DataValue
            :user/log-in app.schema/DataValue
            :user/sign-up app.schema/DataValue
            :user/log-out
            :task/create String
            :task/move-task $ Map Tag TaskWireValue
            :task/update-text $ Map Tag TaskWireValue
            :task/remove-working String
            :task/remove-done String
            :task/touch-working String
            :task/clear-done
            :reel/reset
            :reel/merge
          :examples $ []
          :schema $ quote EnumDef
          :tests $ [] $ %{} 'TestEntry (:name |ui-wire-roundtrip)
            :code $ quote $ let
                creds $ [] |alice |secret
                move $ {} (:id |task-1) (:from :working-tasks) (:to :done-tasks)
                edit $ {} (:id |task-1) (:text |updated) (:group :working-tasks) (:time 1234)
                msg $ {} $ :id |message-1
                route $ {} (:name :done) (:data |2026-11)
              assert=
                format-cirru-edn $ [] :task/create |hello
                format-cirru-edn $ ui-op-to-wire $ UiOp :task/create |hello
              assert=
                format-cirru-edn $ [] :user/log-in creds
                format-cirru-edn $ ui-op-to-wire $ UiOp :user/log-in creds
              assert=
                format-cirru-edn $ [] :task/move-task move
                format-cirru-edn $ ui-op-to-wire $ UiOp :task/move-task move
              assert=
                format-cirru-edn $ [] :task/update-text edit
                format-cirru-edn $ ui-op-to-wire $ UiOp :task/update-text edit
              assert=
                format-cirru-edn $ [] :session/remove-message msg
                format-cirru-edn $ ui-op-to-wire $ UiOp :session/remove-message msg
              assert=
                format-cirru-edn $ [] :router/change route
                format-cirru-edn $ ui-op-to-wire $ UiOp :router/change route
              assert=
                Some $ ServerOp :task/create |hello
                parse-server-input $ format-cirru-edn $ ui-op-to-wire (UiOp :task/create |hello)
            :tags $ #{} :unit
        'User $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct User (:id String) (:name String) (:password String)
            :nickname $ Option String
            :avatar $ Option String
            :working-tasks $ Map String app.schema/Task
            :pending-tasks $ Map String app.schema/Task
            :done-tasks $ Map String app.schema/Task
            :extra $ Map Tag app.schema/DataValue
          :examples $ []
          :schema $ quote StructDef
        'ViewNumbers $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct ViewNumbers (:working Number) (:pending Number) (:done Number) (:sessions Number)
          :examples $ []
          :schema $ quote StructDef
        'ViewRouter $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defenum ViewRouter
            :home $ Map String app.schema/Task
            :pending $ Map String app.schema/Task
            :done app.schema/DoneTasksView
            :profile $ Map Number String
            :unknown Tag $ Map Tag app.schema/DataValue
          :examples $ []
          :schema $ quote EnumDef
        'assoc-wire-field $ %{} 'CodeEntry
          :doc "|Keep the original explicit nil field in persisted and WebSocket maps."
          :code $ quote $ defn assoc-wire-field (fields field value)
            match value
              (:some present) (assoc fields field present)
              (:none) (assoc fields field None)
          :examples $ []
          :schema $ quote $ Fn (Map Tag DataValue) Tag (Option DataValue)
            -> $ Map Tag DataValue
        'data-value->twig-key $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn data-value->twig-key (k)
            match k
              (Tag t)
                recollect.edn-diff/TwigKey :tag $ to-string t
              (String s) (recollect.edn-diff/TwigKey :string s)
              (Number n) (recollect.edn-diff/TwigKey :number n)
              _ $ recollect.edn-diff/TwigKey :string $ format-cirru-edn k
          :examples $ []
          :schema $ quote $ Fn DataValue (-> recollect.edn-diff/TwigKey)
        'data-value->twig-val $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn data-value->twig-val (v)
            match v
              (Bool b) (recollect.edn-diff/TwigVal :bool b)
              (Number n) (recollect.edn-diff/TwigVal :number n)
              (String s) (recollect.edn-diff/TwigVal :string s)
              (Tag t)
                recollect.edn-diff/TwigVal :tag $ to-string t
              (Option _) (recollect.edn-diff/TwigVal :nil)
              (List items)
                recollect.edn-diff/TwigVal :list $ map items data-value->twig-val
              (Map m)
                recollect.edn-diff/TwigVal :map $ map (.to-list m)
                  fn (pair)
                    hint-fn $ Fn (Tuple DataValue DataValue) (-> recollect.edn-diff/TwigEntry)
                    recollect.edn-diff/TwigEntry :key
                      data-value->twig-key $ nth pair 0
                      , :val $ data-value->twig-val $ nth pair 1
          :examples $ []
          :schema $ quote $ Fn DataValue (-> recollect.edn-diff/TwigVal)
        'database $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def database
            {}
              :sessions $ {}
              :users $ {}
          :examples $ []
          :schema $ quote $ Map Tag DataValue
        'database-to-wire $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn database-to-wire (db)
            merge (:extra db)
              assert-type
                {}
                  :users $ filter-map-kv (:users db)
                    fn (id user)
                      MapEntryDecision :keep id $ user-to-wire user
                  :sessions $ filter-map-kv (:sessions db)
                    fn (sid session)
                      MapEntryDecision :keep sid $ session-to-wire session
                Map Tag DataValue
          :examples $ []
          :schema $ quote $ Fn Database
            -> $ Map Tag DataValue
        'decode-client-view $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-client-view (fields)
            let
                session $ decode-map-as
                  .unwrap $ get fields :session
                  Map Tag app.schema/DataValue
                user-fields $ match (get fields :user)
                  (:some value)
                    match
                      try-decode-map-as value $ Map Tag app.schema/DataValue
                      (:ok m) m
                      (:err _) ({})
                  (:none) ({})
                messages $ match (get session :messages)
                  (:some value)
                    decode-map-as value $ Map String app.schema/DataValue
                  (:none) ({})
              ClientView :logged-in?
                decode-map-as
                  .unwrap $ get fields :logged-in?
                  , 'Bool
                , :reel-length
                  decode-map-as
                    .unwrap $ get fields :reel-length
                    , 'Number
                  , :messages messages :router (decode-optional-field fields :router decode-view-router) :numbers (decode-optional-field fields :numbers decode-view-numbers) :user-name
                    decode-optional-field user-fields :name $ fn (value)
                      hint-fn $ Fn DataValue $ -> String
                      decode-map-as value 'String
                    , :color $ decode-optional-field fields :color $ fn (value)
                      hint-fn $ Fn DataValue $ -> String
                      decode-map-as value 'String
          :examples $ []
          :schema $ quote $ Fn (Map Tag DataValue) (-> ClientView)
          :tests $ [] $ %{} 'TestEntry (:name |guest-and-account-wire-fields)
            :code $ quote $ let
                guest $ decode-client-view $ {} (:logged-in? false) (:reel-length 0)
                  :session $ {} (:id 1)
                    :messages $ {}
                account $ decode-client-view $ {} (:logged-in? true) (:reel-length 2)
                  :session $ {} (:id 1)
                    :messages $ {} $ |m1
                      {} (:id |m1) (:text |Message)
                  :user $ {} (:name "|迁移用户🐈") (:extra |retained-in-raw-wire)
                  :router $ {} (:name :home)
                    :data $ {}
                  :numbers $ {} (:working 1) (:pending 2) (:done 3) (:sessions 4)
                  :color |red
              assert= false $ :logged-in? guest
              assert= None $ :router guest
              assert= None $ :numbers guest
              assert= None $ :color guest
              assert= 2 $ :reel-length account
              assert= (Some "|迁移用户🐈") (:user-name account)
              assert= 3 $ :done $ .unwrap (:numbers account)
              assert= (Some |red) (:color account)
            :tags $ #{} :unit
        'decode-credentials $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-credentials (raw)
            if (list? raw)
              let
                  values $ decode-map-as raw $ List String
                if
                  not= 2 $ .len values
                  raise |Expected-two-credential-strings
                Credentials :username
                  .unwrap $ nth values 0
                  , :password $ .unwrap $ nth values 1
              match (try-struct->map raw)
                (:some m) (decode-map-as m 'app.schema/Credentials)
                (:none) (decode-map-as raw 'app.schema/Credentials)
          :examples $ []
          :schema $ quote $ Fn Input (-> Credentials) (:generics Input) (:open :decode)
        'decode-database $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-database (raw)
            let
                fields $ merge database $ normalize-tag-map raw
              Database :users (decode-nullable-field fields :users decode-users) :sessions (decode-nullable-field fields :sessions decode-sessions) :extra $ -> fields (dissoc :users) (dissoc :sessions)
          :examples $ []
          :schema $ quote $ Fn Input (-> Database) (:generics Input)
          :tests $ [] $ %{} 'TestEntry (:name |legacy-domain-and-task-roundtrip)
            :code $ quote $ let
                task $ {} (:id |t1) (:text "|任务🐈") (:time 0) (:mode None) (:extension false)
                user $ {} (:id |u1) (:name "|本地用户🐈") (:password |digest) (:nickname None) (:avatar None)
                  :working-tasks $ {} $ |t1 task
                  :pending-tasks $ {}
                  :done-tasks $ {}
                  :custom-user true
                session $ {} (:id 1) (:user-id |u1) (:nickname None)
                  :router $ {} (:name :home) (:data None)
                  :messages $ {}
                  :custom-session |retained
                raw $ {}
                  :users $ {} $ |u1 user
                  :sessions $ {} $ 1 session
                  :custom-root false
                model $ decode-database raw
              assert= (normalize-tag-map raw) (database-to-wire model)
              assert= model $ decode-database $ database-to-wire model
              assert= "|任务🐈" $ :text $ .unwrap
                get
                  :working-tasks $ .unwrap $ get (:users model) |u1
                  , |t1
              assert= (Some |u1)
                :user-id $ .unwrap $ get (:sessions model) 1
            :tags $ #{} :unit
        'decode-done-tasks-view $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-done-tasks-view (raw)
            let
                fields $ normalize-tag-map raw
              DoneTasksView :cursor
                decode-map-as
                  .unwrap $ get fields :cursor
                  , 'String
                , :months
                  decode-map-as
                    .unwrap $ get fields :months
                    List String
                  , :tasks $ decode-tasks $ .unwrap (get fields :tasks)
          :examples $ []
          :schema $ quote $ Fn Input (-> DoneTasksView) (:generics Input)
        'decode-edit-task $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-edit-task (raw)
            let
                fields $ match (try-struct->map raw)
                  (:some m)
                    decode-map-as m $ Map Tag app.schema/DataValue
                  (:none)
                    decode-map-as raw $ Map Tag app.schema/DataValue
              EditTask :id
                decode-map-as
                  .unwrap $ get fields :id
                  , 'String
                , :group
                  decode-task-group $ .unwrap $ get fields :group
                  , :text
                    decode-map-as
                      .unwrap $ get fields :text
                      , 'String
                    , :time $ decode-map-as
                      .unwrap $ get fields :time
                      , 'Number
          :examples $ []
          :schema $ quote $ Fn Input (-> EditTask) (:generics Input) (:open :decode)
        'decode-move-task $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-move-task (raw)
            let
                fields $ match (try-struct->map raw)
                  (:some m)
                    decode-map-as m $ Map Tag app.schema/DataValue
                  (:none)
                    decode-map-as raw $ Map Tag app.schema/DataValue
              MoveTask :id
                decode-map-as
                  .unwrap $ get fields :id
                  , 'String
                , :from
                  decode-task-group $ .unwrap $ get fields :from
                  , :to $ decode-task-group $ .unwrap (get fields :to)
          :examples $ []
          :schema $ quote $ Fn Input (-> MoveTask) (:generics Input) (:open :decode)
        'decode-nullable-field $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-nullable-field (fields field decoder)
            match (get fields field)
              (:some value) (decoder value)
              (:none)
                decoder $ {}
          :examples $ []
          :schema $ quote $ Fn (Map K DataValue) K
            Fn DataValue $ -> T
            -> T
            :generics K T
        'decode-optional-field $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-optional-field (fields field decoder)
            match (get fields field)
              (:some value)
                match
                  try-decode-map-as value $ Option Unit
                  (:ok _) None
                  (:err _)
                    Some $ decoder value
              (:none) None
          :examples $ []
          :schema $ quote $ Fn (Map Tag Field) Tag
            Fn Field $ -> T
            -> $ Option T
            :generics Field T
        'decode-server-input $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-server-input (raw)
            if (enum? raw)
              match raw
                (:session/connect)
                  Some $ ServerOp :session/connect
                (:session/disconnect)
                  Some $ ServerOp :session/disconnect
                (:session/remove-message value)
                  Some $ ServerOp :session/remove-message $ if (string? value) (decode-map-as value 'String)
                    decode-map-as
                      .unwrap $ get
                        decode-map-as value $ Map Tag Dynamic
                        , :id
                      , 'String
                (:user/log-in value)
                  Some $ ServerOp :user/log-in $ decode-credentials value
                (:user/sign-up value)
                  Some $ ServerOp :user/sign-up $ decode-credentials value
                (:user/log-out)
                  Some $ ServerOp :user/log-out
                (:router/change value)
                  Some $ ServerOp :router/change $ decode-map-as value (Map Tag app.schema/DataValue)
                (:task/create value)
                  Some $ ServerOp :task/create $ decode-map-as value 'String
                (:task/move-task value)
                  Some $ ServerOp :task/move-task $ decode-move-task value
                (:task/update-text value)
                  Some $ ServerOp :task/update-text $ decode-edit-task value
                (:task/remove-working value)
                  Some $ ServerOp :task/remove-working $ decode-map-as value 'String
                (:task/remove-done value)
                  Some $ ServerOp :task/remove-done $ decode-map-as value 'String
                (:task/clear-done value)
                  Some $ ServerOp :task/clear-done
                (:task/clear-done)
                  Some $ ServerOp :task/clear-done
                (:task/touch-working value)
                  Some $ ServerOp :task/touch-working $ decode-map-as value 'String
                (:reel/reset)
                  Some $ ServerOp :reel/reset
                (:reel/merge)
                  Some $ ServerOp :reel/merge
                (:effect/persist)
                  Some $ ServerEffect :persist
                (:effect/ping)
                  Some $ ServerEffect :ping
                _ None
              , None
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Option ServerInput
            :generics Input
            :open :decode
        'decode-session $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-session (raw)
            let
                fields $ merge session $ normalize-tag-map raw
              Session :id
                decode-map-as
                  .unwrap $ get fields :id
                  , 'Number
                , :user-id
                  decode-optional-field fields :user-id $ fn (value)
                    hint-fn $ Fn DataValue $ -> String
                    decode-map-as value 'String
                  , :nickname
                    decode-optional-field fields :nickname $ fn (value)
                      hint-fn $ Fn DataValue $ -> String
                      decode-map-as value 'String
                    , :router
                      decode-nullable-field fields :router $ fn (value)
                        hint-fn $ Fn DataValue $ -> (Map Tag DataValue)
                        decode-map-as value $ Map Tag app.schema/DataValue
                      , :messages
                        decode-nullable-field fields :messages $ fn (value)
                          hint-fn $ Fn DataValue $ -> (Map String DataValue)
                          decode-map-as value $ Map String app.schema/DataValue
                        , :extra $ -> fields (dissoc :id) (dissoc :user-id) (dissoc :nickname) (dissoc :router) (dissoc :messages)
          :examples $ []
          :schema $ quote $ Fn Input (-> Session) (:generics Input)
        'decode-sessions $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-sessions (raw)
            filter-map-kv
              decode-map-as raw $ Map Number app.schema/DataValue
              fn (key value)
                hint-fn $ Fn Number DataValue $ -> (MapEntryDecision Number Session)
                MapEntryDecision :keep key $ decode-session value
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Map Number Session
            :generics Input
        'decode-task $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-task (raw)
            let
                fields $ normalize-tag-map raw
              Task :id
                decode-map-as
                  .unwrap $ get fields :id
                  , 'String
                , :text
                  decode-map-as
                    .unwrap $ get fields :text
                    , 'String
                  , :time
                    decode-map-as
                      .unwrap $ get fields :time
                      , 'Number
                    , :mode
                      decode-optional-field fields :mode $ fn (v)
                        hint-fn $ Fn DataValue $ -> Tag
                        decode-map-as v 'Tag
                      , :extra $ -> fields (dissoc :id) (dissoc :text) (dissoc :time) (dissoc :mode)
          :examples $ []
          :schema $ quote $ Fn Input (-> Task) (:generics Input)
          :tests $ [] $ %{} 'TestEntry (:name |legacy-task-roundtrip-preserves-extension)
            :code $ quote $ let
                raw $ {} (:id |t1) (:text "|迁移任务🐈") (:mode None) (:time 0) (:custom false)
                task $ decode-task raw
              assert= (normalize-tag-map raw) (task-to-wire task)
              assert= task $ decode-task $ task-to-wire task
              assert= "|迁移任务🐈" $ :text task
              assert= None $ :mode task
            :tags $ #{} :unit
        'decode-task-group $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-task-group (raw)
            if (enum? raw) (decode-map-as raw TaskGroup)
              match (decode-map-as raw 'Tag)
                :working-tasks $ TaskGroup :working
                :pending-tasks $ TaskGroup :pending
                :done-tasks $ TaskGroup :done
                _ $ raise |Unknown-task-group
          :examples $ []
          :schema $ quote $ Fn Input (-> TaskGroup) (:generics Input) (:open :decode)
        'decode-tasks $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-tasks (raw)
            filter-map-kv (normalize-string-map raw)
              fn (id value)
                hint-fn $ Fn String DataValue $ -> (MapEntryDecision String Task)
                MapEntryDecision :keep id $ decode-task value
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Map String Task
            :generics Input
        'decode-user $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-user (raw)
            let
                fields $ normalize-tag-map raw
                task-fields $ merge
                  assert-type
                    {}
                      :working-tasks $ {}
                      :pending-tasks $ {}
                      :done-tasks $ {}
                    Map Tag DataValue
                  , fields
              User :id
                decode-map-as
                  .unwrap $ get fields :id
                  , 'String
                , :name
                  decode-map-as
                    .unwrap $ get fields :name
                    , 'String
                  , :password
                    decode-map-as
                      .unwrap $ get fields :password
                      , 'String
                    , :nickname
                      decode-optional-field fields :nickname $ fn (value)
                        hint-fn $ Fn DataValue $ -> String
                        decode-map-as value 'String
                      , :avatar
                        decode-optional-field fields :avatar $ fn (value)
                          hint-fn $ Fn DataValue $ -> String
                          decode-map-as value 'String
                        , :working-tasks (decode-nullable-field task-fields :working-tasks decode-tasks) :pending-tasks (decode-nullable-field task-fields :pending-tasks decode-tasks) :done-tasks (decode-nullable-field task-fields :done-tasks decode-tasks) :extra $ -> fields (dissoc :id) (dissoc :name) (dissoc :password) (dissoc :nickname) (dissoc :avatar) (dissoc :working-tasks) (dissoc :pending-tasks) (dissoc :done-tasks)
          :examples $ []
          :schema $ quote $ Fn Input (-> User) (:generics Input)
        'decode-users $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-users (raw)
            filter-map-kv (normalize-string-map raw)
              fn (key value)
                hint-fn $ Fn String DataValue $ -> (MapEntryDecision String User)
                MapEntryDecision :keep key $ decode-user value
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Map String User
            :generics Input
        'decode-view-numbers $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-view-numbers (raw)
            let
                fields $ normalize-tag-map raw
              ViewNumbers :working
                decode-map-as
                  .unwrap $ get fields :working
                  , 'Number
                , :pending
                  decode-map-as
                    .unwrap $ get fields :pending
                    , 'Number
                  , :done
                    decode-map-as
                      .unwrap $ get fields :done
                      , 'Number
                    , :sessions $ decode-map-as
                      .unwrap $ get fields :sessions
                      , 'Number
          :examples $ []
          :schema $ quote $ Fn Input (-> ViewNumbers) (:generics Input)
        'decode-view-router $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-view-router (raw)
            let
                fields $ decode-map-as raw $ Map Tag app.schema/DataValue
                name $ decode-map-as
                  .unwrap $ get fields :name
                  , Tag
                data $ .unwrap-or (get fields :data) ({})
                payload $ match
                  try-decode-map-as data $ Option Unit
                  (:ok _) ({})
                  (:err _) data
              match name
                :home $ ViewRouter :home $ decode-tasks payload
                :pending $ ViewRouter :pending $ decode-tasks payload
                :done $ ViewRouter :done $ decode-done-tasks-view payload
                :profile $ ViewRouter :profile $ decode-map-as payload (Map Number String)
                _ $ ViewRouter :unknown name fields
          :examples $ []
          :schema $ quote $ Fn Input (-> ViewRouter) (:generics Input)
        'done-tasks-state->value $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn done-tasks-state->value (s)
            assert-type
              {} $ :editing? $ :editing? s
              , respo.schema/StateValue
          :examples $ []
          :schema $ quote $ Fn DoneTasksState (-> respo.schema/StateValue)
        'edn->data-value $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn edn->data-value (v)
            match v
              (:nil) None
              (:bool b) b
              (:number n) n
              (:string s) s
              (:tag t) (to-tag t)
              (:symbol s) s
              (:list items) (map items edn->data-value)
              (:set items)
                map (.to-list items) edn->data-value
              (:map entries)
                let
                    init $ assert-type ({}) (Map DataValue DataValue)
                  foldl (.to-list entries) init $ fn (acc pair)
                    hint-fn $ Fn (Map DataValue DataValue) (Tuple EdnValue EdnValue)
                      -> $ Map DataValue DataValue
                    assoc acc
                      edn->data-value $ nth pair 0
                      edn->data-value $ nth pair 1
          :examples $ []
          :schema $ quote $ Fn EdnValue (-> DataValue)
        'edn->tag-map $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn edn->tag-map (v)
            match v
              (:map entries)
                let
                    init $ assert-type ({}) (Map Tag DataValue)
                  foldl (.to-list entries) init $ fn (acc pair)
                    hint-fn $ Fn (Map Tag DataValue) (Tuple EdnValue EdnValue)
                      -> $ Map Tag DataValue
                    match (nth pair 0)
                      (:tag t)
                        assoc acc (to-tag t)
                          edn->data-value $ nth pair 1
                      _ acc
              _ $ assert-type ({}) (Map Tag DataValue)
          :examples $ []
          :schema $ quote $ Fn EdnValue
            -> $ Map Tag DataValue
        'login-state->value $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn login-state->value (s)
            assert-type
              {}
                :username $ :username s
                :password $ :password s
              , respo.schema/StateValue
          :examples $ []
          :schema $ quote $ Fn LoginState (-> respo.schema/StateValue)
        'normalize-string-map $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn normalize-string-map (raw)
            match
              try-decode-map-as raw $ Map String app.schema/DataValue
              (:ok m) m
              (:err _)
                match
                  edn:parse $ format-cirru-edn raw
                  (:ok edn)
                    match edn
                      (:map entries)
                        let
                            init $ assert-type ({}) (Map String DataValue)
                          foldl (.to-list entries) init $ fn (acc pair)
                            hint-fn $ Fn (Map String DataValue) (Tuple EdnValue EdnValue)
                              -> $ Map String DataValue
                            match (nth pair 0)
                              (:string s)
                                assoc acc s $ edn->data-value $ nth pair 1
                              _ acc
                      _ $ raise "|Expected string-keyed map"
                  (:err detail)
                    raise $ str "|Failed to decode string map: " detail
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Map String DataValue
            :generics Input
        'normalize-tag-map $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn normalize-tag-map (raw)
            match
              try-decode-map-as raw $ Map Tag app.schema/DataValue
              (:ok m) m
              (:err _)
                match
                  edn:parse $ format-cirru-edn raw
                  (:ok edn) (edn->tag-map edn)
                  (:err detail)
                    raise $ str "|Failed to decode tag map: " detail
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Map Tag DataValue
            :generics Input
        'parse-server-input $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn parse-server-input (raw)
            let
                trimmed $ trim raw
                normalized $ cond
                    starts-with? trimmed "|:: "
                    str "|[] " $ .slice trimmed 3
                  (starts-with? trimmed "|[] ") trimmed
                  true |
              if (empty? normalized) None $ match (edn:parse normalized)
                (:err _) None
                (:ok value)
                  match value
                    (:list items)
                      if (empty? items) None $ let
                          head $ .unwrap $ .get items 0
                          len $ .len items
                          op-name $ match head
                            (:symbol s) (Some s)
                            (:tag s) (Some s)
                            _ None
                        match op-name
                          (:none) None
                          (:some name)
                            case name
                              |session/connect $ Some $ ServerOp :session/connect
                              |session/disconnect $ Some $ ServerOp :session/disconnect
                              |session/remove-message $ if (= 2 len)
                                match
                                  .unwrap $ .get items 1
                                  (:string id)
                                    Some $ ServerOp :session/remove-message id
                                  (:map m)
                                    match
                                      get m $ EdnValue :tag |id
                                      (:some v)
                                        match v
                                          (:string id)
                                            Some $ ServerOp :session/remove-message id
                                          _ None
                                      (:none) None
                                  _ None
                                , None
                              |user/log-in $ if (= 2 len)
                                Some $ ServerOp :user/log-in $ decode-credentials
                                  edn->data-value $ .unwrap $ .get items 1
                                , None
                              |user/sign-up $ if (= 2 len)
                                Some $ ServerOp :user/sign-up $ decode-credentials
                                  edn->data-value $ .unwrap $ .get items 1
                                , None
                              |user/log-out $ Some $ ServerOp :user/log-out
                              |router/change $ if (= 2 len)
                                Some $ ServerOp :router/change $ edn->tag-map
                                  .unwrap $ .get items 1
                                , None
                              |task/create $ if (= 2 len)
                                match
                                  .unwrap $ .get items 1
                                  (:string text)
                                    Some $ ServerOp :task/create text
                                  _ None
                                , None
                              |task/move-task $ if (= 2 len)
                                Some $ ServerOp :task/move-task $ decode-move-task
                                  edn->tag-map $ .unwrap $ .get items 1
                                , None
                              |task/update-text $ if (= 2 len)
                                Some $ ServerOp :task/update-text $ decode-edit-task
                                  edn->tag-map $ .unwrap $ .get items 1
                                , None
                              |task/remove-working $ if (= 2 len)
                                match
                                  .unwrap $ .get items 1
                                  (:string id)
                                    Some $ ServerOp :task/remove-working id
                                  _ None
                                , None
                              |task/remove-done $ if (= 2 len)
                                match
                                  .unwrap $ .get items 1
                                  (:string id)
                                    Some $ ServerOp :task/remove-done id
                                  _ None
                                , None
                              |task/clear-done $ Some $ ServerOp :task/clear-done
                              |task/touch-working $ if (= 2 len)
                                match
                                  .unwrap $ .get items 1
                                  (:string id)
                                    Some $ ServerOp :task/touch-working id
                                  _ None
                                , None
                              |reel/reset $ Some $ ServerOp :reel/reset
                              |reel/merge $ Some $ ServerOp :reel/merge
                              |effect/persist $ Some $ ServerEffect :persist
                              |effect/ping $ Some $ ServerEffect :ping
                              name None
                    _ None
          :examples $ []
          :schema $ quote $ Fn String
            -> $ Option ServerInput
        'read-done-tasks-state $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn read-done-tasks-state (raw)
            let
                m $ match
                  try-decode-map-as raw $ Map Tag app.schema/DataValue
                  (:ok fields) fields
                  (:err _) ({})
              decode-map-as
                merge
                  assert-type
                    {} $ :editing? false
                    Map Tag DataValue
                  , m
                , 'app.schema/DoneTasksState
          :examples $ []
          :schema $ quote $ Fn Input (-> DoneTasksState) (:generics Input)
        'read-login-state $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn read-login-state (raw)
            let
                m $ match
                  try-decode-map-as raw $ Map Tag app.schema/DataValue
                  (:ok fields) fields
                  (:err _) ({})
              decode-map-as
                merge
                  assert-type
                    {} (:username |) (:password |)
                    Map Tag DataValue
                  , m
                , 'app.schema/LoginState
          :examples $ []
          :schema $ quote $ Fn Input (-> LoginState) (:generics Input)
        'read-task-card-state $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn read-task-card-state (raw text)
            let
                m $ match
                  try-decode-map-as raw $ Map Tag app.schema/DataValue
                  (:ok fields) fields
                  (:err _) ({})
              decode-map-as
                merge
                  assert-type
                    {} (:show-menu? false) (:show-editor? false) (:task-draft text)
                    Map Tag DataValue
                  , m
                , 'app.schema/TaskCardState
          :examples $ []
          :schema $ quote $ Fn Input String (-> TaskCardState) (:generics Input)
        'session $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def session
            {} (:user-id None) (:id None) (:nickname None)
              :router $ {} (:name :home) (:data None)
              :messages $ {}
          :examples $ []
          :schema $ quote $ Map Tag DataValue
        'session-to-wire $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn session-to-wire (session)
            ->
              merge (:extra session)
                assert-type
                  {}
                    :id $ :id session
                    :router $ :router session
                    :messages $ :messages session
                  Map Tag DataValue
              assoc-wire-field :user-id $ :user-id session
              assoc-wire-field :nickname $ :nickname session
          :examples $ []
          :schema $ quote $ Fn Session
            -> $ Map Tag DataValue
        'sorted-task-values $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn sorted-task-values (tasks)
            ->
              map-list-kv tasks $ fn (id task) task
              .sort-by $ fn (task)
                negate $ :time task
          :examples $ []
          :schema $ quote $ Fn (Map String Task)
            -> $ List Task
        'task-card-state->value $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn task-card-state->value (s)
            assert-type
              {}
                :show-menu? $ :show-menu? s
                :show-editor? $ :show-editor? s
                :task-draft $ :task-draft s
              , respo.schema/StateValue
          :examples $ []
          :schema $ quote $ Fn TaskCardState (-> respo.schema/StateValue)
        'task-to-wire $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn task-to-wire (task)
            ->
              merge (:extra task)
                assert-type
                  {}
                    :id $ :id task
                    :text $ :text task
                    :time $ :time task
                  Map Tag DataValue
              assoc-wire-field :mode $ :mode task
          :examples $ []
          :schema $ quote $ Fn Task
            -> $ Map Tag DataValue
        'tasks-to-wire $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn tasks-to-wire (tasks)
            filter-map-kv tasks $ fn (id task)
              MapEntryDecision :keep id $ task-to-wire task
          :examples $ []
          :schema $ quote $ Fn (Map String Task)
            -> $ Map String $ Map Tag DataValue
        'twig-key->data-value $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-key->data-value (k)
            match k
              (:tag t) (to-tag t)
              (:string s) s
              (:number n) n
          :examples $ []
          :schema $ quote $ Fn recollect.edn-diff/TwigKey (-> DataValue)
        'twig-val->data-value $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-val->data-value (v)
            match v
              (:nil) None
              (:bool b) b
              (:number n) n
              (:string s) s
              (:tag t) (to-tag t)
              (:list items) (map items twig-val->data-value)
              (:map entries)
                let
                    init $ assert-type ({}) (Map DataValue DataValue)
                  foldl entries init $ fn (acc entry)
                    hint-fn $ Fn (Map DataValue DataValue) recollect.edn-diff/TwigEntry $ -> (Map DataValue DataValue)
                    assoc acc
                      twig-key->data-value $ :key entry
                      twig-val->data-value $ :val entry
          :examples $ []
          :schema $ quote $ Fn recollect.edn-diff/TwigVal (-> DataValue)
        'twig-val->tag-map $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-val->tag-map (v)
            match v
              (:map entries)
                let
                    init $ assert-type ({}) (Map Tag DataValue)
                  foldl entries init $ fn (acc entry)
                    hint-fn $ Fn (Map Tag DataValue) recollect.edn-diff/TwigEntry $ -> (Map Tag DataValue)
                    match (:key entry)
                      (:tag t)
                        assoc acc (to-tag t)
                          twig-val->data-value $ :val entry
                      _ acc
              _ $ assert-type ({}) (Map Tag DataValue)
          :examples $ []
          :schema $ quote $ Fn recollect.edn-diff/TwigVal
            -> $ Map Tag DataValue
        'ui-op-to-wire $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn ui-op-to-wire (op)
            let
                empty-wire $ assert-type ([]) (List DataValue)
              match op
                (:states _ _) (raise |local-state-op-cannot-be-sent)
                (:effect/connect) (conj empty-wire :effect/connect)
                (:session/remove-message data)
                  let
                      payload $ match (get data :id)
                        (:some v)
                          match v
                            (String id)
                              {} $ :id id
                            _ $ {}
                        (:none) ({})
                    -> empty-wire (conj :session/remove-message) (conj payload)
                (:router/change data)
                  -> empty-wire (conj :router/change) (conj data)
                (:user/log-in data)
                  -> empty-wire (conj :user/log-in) (conj data)
                (:user/sign-up data)
                  -> empty-wire (conj :user/sign-up) (conj data)
                (:user/log-out) (conj empty-wire :user/log-out)
                (:task/create data)
                  -> empty-wire (conj :task/create) (conj data)
                (:task/move-task data)
                  -> empty-wire (conj :task/move-task) (conj data)
                (:task/update-text data)
                  -> empty-wire (conj :task/update-text) (conj data)
                (:task/remove-working id)
                  -> empty-wire (conj :task/remove-working) (conj id)
                (:task/remove-done id)
                  -> empty-wire (conj :task/remove-done) (conj id)
                (:task/touch-working id)
                  -> empty-wire (conj :task/touch-working) (conj id)
                (:task/clear-done) (conj empty-wire :task/clear-done)
                (:reel/reset) (conj empty-wire :reel/reset)
                (:reel/merge) (conj empty-wire :reel/merge)
          :examples $ []
          :schema $ quote $ Fn UiOp
            -> $ List DataValue
        'user-to-wire $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn user-to-wire (user)
            ->
              merge (:extra user)
                assert-type
                  {}
                    :id $ :id user
                    :name $ :name user
                    :password $ :password user
                    :working-tasks $ tasks-to-wire $ :working-tasks user
                    :pending-tasks $ tasks-to-wire $ :pending-tasks user
                    :done-tasks $ tasks-to-wire $ :done-tasks user
                  Map Tag DataValue
              assoc-wire-field :nickname $ :nickname user
              assoc-wire-field :avatar $ :avatar user
          :examples $ []
          :schema $ quote $ Fn User
            -> $ Map Tag DataValue
        'view-route-selected? $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn view-route-selected? (router name)
            match router
              (:some value)
                match value
                  (:home _tasks) (= name :home)
                  (:pending _tasks) (= name :pending)
                  (:done _view) (= name :done)
                  (:profile _users) (= name :profile)
                  (:unknown tag _raw) (= name tag)
              (:none) false
          :examples $ []
          :schema $ quote $ Fn (Option ViewRouter) Tag (-> Bool)
        'working-task-positions $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn working-task-positions (tasks)
            -> (sorted-task-values tasks)
              .map-indexed $ fn (idx task) (TaskPosition :index idx :task task)
              .sort-by $ fn (position)
                :id $ :task position
          :examples $ []
          :schema $ quote $ Fn (Map String Task)
            -> $ List TaskPosition
          :tests $ [] $ %{} 'TestEntry (:name |preserve-time-position-and-key-render-order)
            :code $ quote $ let
                tasks $ {}
                  |a $ {} (:id |a) (:text |A) (:mode None) (:time 1)
                  |z $ {} (:id |z) (:text |Z) (:mode None) (:time 3)
                  |m $ {} (:id |m) (:text |M) (:mode None) (:time 2)
                decoded $ decode-tasks tasks
              assert= ([] |z |m |a)
                map (sorted-task-values decoded)
                  fn (task) (:id task)
              assert=
                [] ([] |a 2) ([] |m 1) ([] |z 0)
                map (working-task-positions decoded)
                  fn (position)
                    []
                      :id $ :task position
                      :index position
            :tags $ #{} :unit
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.schema
    'app.server $ %{} 'FileEntry
      :defs $ {}
        '*client-caches $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *client-caches ({})
          :examples $ []
          :schema $ quote $ Ref (Map Number recollect.edn-diff/TwigVal)
        '*initial-db $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *initial-db
            if
              path-exists? $ dbg storage-file
              do (println "|Found local EDN data")
                schema/decode-database $ match
                  edn:parse $ read-file storage-file
                  (:ok edn) (schema/edn->tag-map edn)
                  (:err detail)
                    raise $ str "|Failed to parse storage.cirru: " detail
              do (println "|Found no data") (schema/decode-database schema/database)
          :examples $ []
          :schema $ quote $ Ref schema/Database
        '*reader-reel $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *reader-reel @*reel
          :examples $ []
          :schema $ quote $ Ref (cumulo-reel.core/ReelState schema/Database)
        '*reel $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *reel
            cumulo-reel.core/ReelState :base @*initial-db :db @*initial-db :records ([]) :merged? false
          :examples $ []
          :schema $ quote $ Ref (cumulo-reel.core/ReelState schema/Database)
        'dispatch! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn dispatch! (op sid)
            when config/dev? $ println |Dispatch! op sid
            match op
              (app.schema/ServerEffect effect)
                match effect
                  (:persist) (persist-db!)
                  (:ping)
                    do (wss-send! sid "|[] :effect/pong") &unit
              (app.schema/ServerOp action)
                reset! *reel $ reel-reducer @*reel updater action sid (generate-id!)
                  calcit.std.date/get-timestamp $ get-time!
                  , config/dev?
            , &unit
          :examples $ []
          :schema $ quote $ Fn schema/ServerInput Number (-> Unit) (:features :io :state)
        'get-backup-path! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn get-backup-path! ()
            let
                now $ extract-time $ get-time!
              join-path calcit-dirname |backups
                str $ .unwrap $ get now :month
                str
                  .unwrap $ get now :day
                  , |-snapshot.cirru
          :examples $ []
          :schema $ quote $ Fn (-> String)
        'main! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn main! ()
            println "|Running mode:" $ if config/dev? |dev |release
            let
                port $ .unwrap-or
                  parse-float $ .unwrap-or (get-env |port)
                    str $ :port config/site
                  :port config/site
              run-server! port
              println $ str "|Server started on port:" port
            identity @*reader-reel
            calcit.std.time/set-interval! 200 $ fn () $ render-loop!
            calcit.std.time/set-interval! 600000 $ fn () $ persist-db!
            on-control-c on-exit!
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'on-exit! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn on-exit! () (persist-db!) (quit! 0)
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'persist-db! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn persist-db! ()
            let
                file-content $ format-cirru-edn $ assoc
                  schema/database-to-wire $ :db @*reel
                  , :sessions ({})
                storage-path storage-file
                backup-path $ get-backup-path!
              check-write-file! storage-path file-content
              check-write-file! backup-path file-content
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :state)
        'reload! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn reload! () (println "|Code updated..")
            if (not config/dev?) (raise "|reloading only happens in dev mode")
            reset! *reader-reel @*reel
            sync-clients! @*reader-reel
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'render-loop! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn render-loop! ()
            when
              not $ identical? @*reader-reel @*reel
              reset! *reader-reel @*reel
              sync-clients! @*reader-reel
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :state)
        'run-server! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn run-server! (port)
            wss-serve!
              {} $ :port port
              fn (event)
                hint-fn $ Fn wss.core/WssEvent $ -> Unit
                match event
                  (:connect sid)
                    do
                      dispatch! (schema/ServerOp :session/connect) sid
                      println "|New client."
                  (:message sid msg)
                    let
                        decoded $ try (schema/parse-server-input msg)
                          fn (_error) None
                      match decoded
                        (:some input) (dispatch! input sid)
                        (:none) (eprintln "|Invalid or unknown Woodenlist wire operation")
                  (:disconnect sid)
                    do (println "|Client closed!")
                      dispatch! (schema/ServerOp :session/disconnect) sid
                  _ $ eprintln "|unknown data:" event
                , &unit
          :examples $ []
          :schema $ quote $ Fn Number (-> FfiTask) (:features :io :state)
        'storage-file $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def storage-file
            if (empty? calcit-dirname)
              str calcit-dirname $ :storage-file config/site
              str calcit-dirname |/ $ :storage-file config/site
          :examples $ []
          :schema $ quote String
        'sync-clients! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn sync-clients! (reel)
            let
                reel-length $ .len $ :records reel
              wss-each! $ fn (sid)
                hint-fn $ Fn Number $ -> Unit
                let
                    db $ :db reel
                    session $ get (:sessions db) sid
                    new-store $ twig-container db session reel-length
                    next-twig $ schema/data-value->twig-val new-store
                    frame? $ diff-client-twig (get @*client-caches sid) next-twig
                  match frame?
                    (:some frame)
                      do (wss-send! sid frame) (swap! *client-caches assoc sid next-twig)
                    (:none) &unit
                  , &unit
            , &unit
          :examples $ []
          :schema $ quote $ Fn (cumulo-reel.core/ReelState schema/Database) (-> Unit) (:features :state)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.server
          :require (app.schema :as schema)
            app.updater :refer $ updater
            cumulo-reel.core :refer $ reel-reducer
            app.config :as config
            app.twig.container :refer $ twig-container
            wss.core :refer $ wss-serve! wss-send! wss-each!
            app.$meta :refer $ calcit-dirname
            calcit.std.fs :refer $ path-exists? check-write-file!
            calcit.std.date :refer $ get-time! extract-time
            calcit.std.path :refer $ join-path
            recollect.edn-diff :refer $ diff-client-twig
    'app.style $ %{} 'FileEntry
      :defs $ {}
        'button $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def button
            merge ui/button $ {} $ :border-radius |16px
          :examples $ []
          :schema $ quote $ Map Tag respo.schema/CssValue
        'link $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def link
            {} (:text-decoration :underline) (:cursor :pointer)
              :color $ hsl 240 80 80
              :font-family ui/font-fancy
          :examples $ []
          :schema $ quote $ Map Tag respo.schema/CssValue
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.style
          :require
            respo-ui.core :refer $ hsl
            respo-ui.core :as ui
    'app.twig.container $ %{} 'FileEntry
      :defs $ {}
        'twig-container $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-container (db maybe-session reel-length)
            let
                raw-session $ match maybe-session
                  (:some session) (schema/session-to-wire session)
                  (:none) schema/session
                base-data $ assert-type
                  {} (:logged-in? false) (:session raw-session) (:reel-length reel-length)
                  Map Tag schema/DataValue
              match maybe-session
                (:none) base-data
                (:some session)
                  match (:user-id session)
                    (:none) base-data
                    (:some uid)
                      let
                          user $ .unwrap $ get (:users db) uid
                          router $ :router session
                          route $ schema/decode-optional-field router :name $ fn (value)
                            hint-fn $ Fn schema/DataValue $ -> Tag
                            decode-map-as value 'Tag
                          route-data $ match route
                            (:none)
                              assert-type ({}) schema/DataValue
                            (:some name)
                              match name
                                :home $ assert-type
                                  schema/tasks-to-wire $ :working-tasks user
                                  , schema/DataValue
                                :pending $ assert-type
                                  schema/tasks-to-wire $ :pending-tasks user
                                  , schema/DataValue
                                :profile $ assert-type
                                  twig-members (:sessions db) (:users db)
                                  , schema/DataValue
                                :done $ assert-type
                                  twig-done-tasks (:done-tasks user)
                                    schema/decode-optional-field router :data $ fn (value)
                                      hint-fn $ Fn schema/DataValue $ -> String
                                      decode-map-as value String
                                  , schema/DataValue
                                _ $ assert-type ({}) schema/DataValue
                        merge base-data $ assert-type
                          {} (:logged-in? true)
                            :user $ twig-user user
                            :router $ assoc router :data route-data
                            :numbers $ assert-type
                              {}
                                :sessions $ .len $ :sessions db
                                :working $ .len $ :working-tasks user
                                :pending $ .len $ :pending-tasks user
                                :done $ .len $ :done-tasks user
                              Map Tag schema/DataValue
                            :color $ rand-hex-color!
                          Map Tag schema/DataValue
          :examples $ []
          :schema $ quote $ Fn schema/Database (Option schema/Session) Number
            -> $ Map Tag schema/DataValue
        'twig-done-tasks $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-done-tasks (done-tasks year-month)
            let
                year-months $ distinct $ map-list-kv done-tasks
                  fn (id task)
                    wrap-format-time (:time task) |%Y-%m
                cursor $ match year-month
                  (:some selected) selected
                  (:none)
                    -> year-months
                      sort $ fn (a b) (.compare b a)
                      get 0
                      .unwrap-or |
                reading-tasks $ filter-map-kv done-tasks $ fn (id task)
                  if
                    = cursor $ wrap-format-time (:time task) |%Y-%m
                    MapEntryDecision :keep id task
                    MapEntryDecision :drop
              assert-type
                {} (:months year-months) (:cursor cursor)
                  :tasks $ schema/tasks-to-wire reading-tasks
                Map Tag schema/DataValue
          :examples $ []
          :schema $ quote $ Fn (Map String schema/Task) (Option String)
            -> $ Map Tag schema/DataValue
          :tests $ [] $ %{} 'TestEntry (:name |legacy-month-selection-and-wire-format)
            :code $ quote $ let
                september $ {} (:id |s) (:text |September) (:mode :working) (:time 1789732800000)
                october $ {} (:id |o) (:text |October) (:mode :working) (:time 1792324800000) (:custom |retained)
                tasks $ {} (|s september) (|o october)
                selected $ twig-done-tasks (schema/decode-tasks tasks) (Some |2026-09)
                latest $ twig-done-tasks (schema/decode-tasks tasks) None
                empty-result $ twig-done-tasks ({}) None
              assert= |2026-09 $ .unwrap $ get selected :cursor
              assert=
                {} $ |s september
                .unwrap $ get selected :tasks
              assert= |2026-10 $ .unwrap $ get latest :cursor
              assert=
                {} $ |o october
                .unwrap $ get latest :tasks
              assert= | $ .unwrap $ get empty-result :cursor
              assert= ({})
                .unwrap $ get empty-result :tasks
            :tags $ #{} :unit
        'twig-members $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-members (sessions users)
            filter-map-kv sessions $ fn (sid session)
              MapEntryDecision :keep sid $ match (:user-id session)
                (:none) |unknown
                (:some uid)
                  match (get users uid)
                    (:some user) (:name user)
                    (:none) |unknown
          :examples $ []
          :schema $ quote $ Fn (Map Number schema/Session) (Map String schema/User)
            -> $ Map Number String
        'wrap-format-time $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn wrap-format-time (stamp format)
            format-time (calcit.std.date/Date0 :date stamp) (Some format)
          :examples $ []
          :schema $ quote $ Fn Number String (-> String)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.twig.container
          :require
            app.twig.user :refer $ twig-user
            app.schema :as schema
            calcit.std.rand :refer $ rand-hex-color!
            calcit.std.date :refer $ extract-time format-time
    'app.twig.user $ %{} 'FileEntry
      :defs $ {} $ 'twig-user
        %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-user (user)
            -> (app.schema/user-to-wire user) (dissoc :password) (dissoc :done-tasks) (dissoc :working-tasks) (dissoc :pending-tasks)
          :examples $ []
          :schema $ quote $ Fn app.schema/User
            -> $ Map Tag app.schema/DataValue
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.twig.user (:require)
    'app.updater $ %{} 'FileEntry
      :defs $ {} $ 'updater
        %{} 'CodeEntry (:doc |)
          :code $ quote $ defn updater (db op sid op-id op-time)
            match op
              (:session/connect) (session/connect db sid op-id op-time)
              (:session/disconnect) (session/disconnect db sid op-id op-time)
              (:user/log-in data) (user/log-in db data sid op-id op-time)
              (:user/sign-up data) (user/sign-up db data sid op-id op-time)
              (:user/log-out) (user/log-out db sid op-id op-time)
              (:session/remove-message data) (session/remove-message db data sid op-id op-time)
              (:router/change data) (router/change db data sid op-id op-time)
              (:task/create data) (task/create db data sid op-id op-time)
              (:task/move-task data) (task/move-task db data sid op-id op-time)
              (:task/update-text data) (task/update-text db data sid op-id op-time)
              (:task/remove-done data) (task/remove-done db data sid op-id op-time)
              (:task/clear-done) (task/clear-done db sid op-id op-time)
              (:task/remove-working data) (task/remove-working db data sid op-id op-time)
              (:task/touch-working data) (task/touch-working db data sid op-id op-time)
              (:reel/reset) db
              (:reel/merge) db
          :examples $ []
          :schema $ quote $ Fn app.schema/Database app.schema/ServerOp Number String Number (-> app.schema/Database)
          :tests $ []
            %{} 'TestEntry (:name |account-task-lifecycle-and-real-reel-replay)
              :code $ quote $ let
                  base $ app.schema/decode-database app.schema/database
                  initial $ assert-type (cumulo-reel.core/init-typed-reel base) (cumulo-reel.core/TypedReelState app.schema/Database app.schema/ServerOp Number String)
                  step $ fn (reel op id time)
                    hint-fn $ Fn (cumulo-reel.core/TypedReelState app.schema/Database app.schema/ServerOp Number String) WireOp String Number (:generics WireOp)
                      -> $ cumulo-reel.core/TypedReelState app.schema/Database app.schema/ServerOp Number String
                    cumulo-reel.core/reel-reducer-pure reel updater
                      cumulo-reel.core/ReelOp :domain $ match
                        .unwrap $ app.schema/decode-server-input op
                        (app.schema/ServerOp action) action
                        _ $ raise "|Expected a recordable operation"
                      , 1 id time true
                  connected $ step initial (app.schema/ServerOp :session/connect) |connect 0
                  signed-up $ step connected
                    app.schema/UiOp :user/sign-up $ [] "|用户🐈" |synthetic-password
                    , |u1 1
                  created $ step signed-up (app.schema/UiOp :task/create "|原始任务🐈") |t1 2
                  touched $ step created (app.schema/UiOp :task/touch-working |t1) |touch 3
                  edited $ step touched
                    app.schema/UiOp :task/update-text $ {} (:id |t1) (:group :working-tasks) (:text "|已编辑🐈") (:time 4)
                    , |edit 99
                  pending $ step edited
                    app.schema/UiOp :task/move-task $ {} (:id |t1) (:from :working-tasks) (:to :pending-tasks)
                    , |move1 5
                  done $ step pending
                    app.schema/UiOp :task/move-task $ {} (:id |t1) (:from :pending-tasks) (:to :done-tasks)
                    , |move2 6
                  cleared $ step done (app.schema/UiOp :task/clear-done) |clear 7
                  refreshed $ cumulo-reel.core/refresh-typed-reel cleared base updater
                  user-at $ fn (reel)
                    hint-fn $ Fn (cumulo-reel.core/TypedReelState app.schema/Database app.schema/ServerOp Number String) (-> app.schema/User)
                    .unwrap $ get
                      :users $ :db reel
                      , |u1
                  task-at $ .unwrap $ get
                    :done-tasks $ user-at done
                    , |t1
                assert= 8 $ .len $ :records cleared
                assert= "|已编辑🐈" $ :text task-at
                assert= 6 $ :time task-at
                assert= (Some :working) (:mode task-at)
                assert= 4 $ :time $ .unwrap
                  get
                    :working-tasks $ user-at edited
                    , |t1
                assert= 0 $ .len $ :working-tasks (user-at pending)
                assert= 1 $ .len $ :pending-tasks (user-at pending)
                assert= 0 $ .len $ :done-tasks (user-at cleared)
                assert=
                  app.schema/database-to-wire $ :db cleared
                  app.schema/database-to-wire $ :db refreshed
                assert= (Some |u1)
                  :user-id $ app.updater.session/get-session (:db refreshed) 1
                assert=
                  Some $ app.schema/ServerEffect :ping
                  app.schema/parse-server-input "|:: :effect/ping"
                assert= None $ app.schema/parse-server-input "|:: :unrecognized"
              :tags $ #{} :unit
            %{} 'TestEntry (:name |stale-edit-keeps-server-alive)
              :code $ quote $ let
                  base $ app.schema/decode-database app.schema/database
                  connected $ updater base (app.schema/ServerOp :session/connect) 1 |connect 0
                  registered $ updater connected
                    app.schema/ServerOp :user/sign-up $ app.schema/Credentials :username |local :password |test
                    , 1 |u1 1
                  stale $ updater registered
                    app.schema/ServerOp :task/update-text $ app.schema/EditTask :id |missing :group (app.schema/TaskGroup :working) :text |late :time 2
                    , 1 |edit 2
                  session $ app.updater.session/get-session stale 1
                assert= true $ contains? (:messages session) |edit
                assert= (:users registered) (:users stale)
              :tags $ #{} :unit
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.updater
          :require (app.updater.session :as session) (app.updater.user :as user) (app.updater.router :as router) (app.updater.task :as task)
    'app.updater.router $ %{} 'FileEntry
      :defs $ {} $ 'change
        %{} 'CodeEntry (:doc |)
          :code $ quote $ defn change (db route sid op-id op-time)
            let
                session $ app.updater.session/get-session db sid
              app.updater.session/put-session db sid $ struct-with session $ :router route
          :examples $ []
          :schema $ quote $ Fn app.schema/Database (Map Tag app.schema/DataValue) Number String Number (-> app.schema/Database)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.updater.router
    'app.updater.session $ %{} 'FileEntry
      :defs $ {}
        'add-message $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn add-message (db sid id text)
            let
                session $ get-session db sid
              put-session db sid $ struct-with session $ :messages
                assoc (:messages session) id $ {} (:id id) (:text text)
          :examples $ []
          :schema $ quote $ Fn schema/Database Number String String (-> schema/Database)
        'connect $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn connect (db sid op-id op-time)
            put-session db sid $ schema/decode-session $ assoc schema/session :id sid
          :examples $ []
          :schema $ quote $ Fn schema/Database Number String Number (-> schema/Database)
        'disconnect $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn disconnect (db sid op-id op-time)
            struct-with db $ :sessions $ dissoc (:sessions db) sid
          :examples $ []
          :schema $ quote $ Fn schema/Database Number String Number (-> schema/Database)
        'get-session $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn get-session (db sid)
            .unwrap $ get (:sessions db) sid
          :examples $ []
          :schema $ quote $ Fn schema/Database Number (-> schema/Session)
        'put-session $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn put-session (db sid session)
            struct-with db $ :sessions $ assoc (:sessions db) sid session
          :examples $ []
          :schema $ quote $ Fn schema/Database Number schema/Session (-> schema/Database)
        'remove-message $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn remove-message (db id sid op-id op-time)
            let
                session $ get-session db sid
              put-session db sid $ struct-with session $ :messages
                dissoc (:messages session) id
          :examples $ []
          :schema $ quote $ Fn schema/Database String Number String Number (-> schema/Database)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.updater.session
          :require $ app.schema :as schema
    'app.updater.task $ %{} 'FileEntry
      :defs $ {}
        'clear-done $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn clear-done (db sid op-id op-time)
            put-user db sid $ struct-with (get-user db sid)
              :done-tasks $ {}
          :examples $ []
          :schema $ quote $ Fn schema/Database Number String Number (-> schema/Database)
        'create $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn create (db text sid op-id op-time)
            let
                user $ get-user db sid
                task $ schema/Task :id op-id :text text :time op-time :mode (Some :working) :extra $ {}
              put-user db sid $ struct-with user $ :working-tasks
                assoc (:working-tasks user) op-id task
          :examples $ []
          :schema $ quote $ Fn schema/Database String Number String Number (-> schema/Database)
          :tests $ [] $ %{} 'TestEntry (:name |create-task-under-session-user-id)
            :code $ quote $ let
                db $ schema/decode-database $ {}
                  :users $ {} $ |u1
                    {} (:id |u1) (:name |User) (:password |digest)
                      :working-tasks $ {}
                  :sessions $ {} $ 1
                    {} (:id 1) (:user-id |u1)
                changed $ create db |Synthetic-task 1 |t1 1
              assert= |Synthetic-task $ :text $ .unwrap
                get
                  :working-tasks $ get-user changed 1
                  , |t1
              assert= 1 $ .len $ :users changed
            :tags $ #{} :unit
        'get-user $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn get-user (db sid)
            .unwrap $ get (:users db) (session-user-id db sid)
          :examples $ []
          :schema $ quote $ Fn schema/Database Number (-> schema/User)
        'group-tasks $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn group-tasks (user group)
            match group
              (:working) (:working-tasks user)
              (:pending) (:pending-tasks user)
              (:done) (:done-tasks user)
          :examples $ []
          :schema $ quote $ Fn schema/User schema/TaskGroup
            -> $ Map String schema/Task
        'move-task $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn move-task (db move sid op-id op-time)
            let
                user $ get-user db sid
                from-tasks $ group-tasks user $ :from move
                task-id $ :id move
              match (get from-tasks task-id)
                (:some task)
                  let
                      target-user $ with-tasks user (:to move)
                        assoc
                          group-tasks user $ :to move
                          , task-id $ struct-with task $ :time op-time
                    put-user db sid $ with-tasks target-user (:from move)
                      dissoc
                        group-tasks target-user $ :from move
                        , task-id
                (:none) (app.updater.session/add-message db sid op-id "|No such task")
          :examples $ []
          :schema $ quote $ Fn schema/Database schema/MoveTask Number String Number (-> schema/Database)
        'put-user $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn put-user (db sid user)
            struct-with db $ :users $ assoc (:users db) (session-user-id db sid) user
          :examples $ []
          :schema $ quote $ Fn schema/Database Number schema/User (-> schema/Database)
        'remove-done $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn remove-done (db id sid op-id op-time)
            let
                user $ get-user db sid
              put-user db sid $ struct-with user $ :done-tasks
                dissoc (:done-tasks user) id
          :examples $ []
          :schema $ quote $ Fn schema/Database String Number String Number (-> schema/Database)
        'remove-working $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn remove-working (db id sid op-id op-time)
            let
                user $ get-user db sid
              put-user db sid $ struct-with user $ :working-tasks
                dissoc (:working-tasks user) id
          :examples $ []
          :schema $ quote $ Fn schema/Database String Number String Number (-> schema/Database)
        'session-user-id $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn session-user-id (db sid)
            .unwrap $ :user-id $ app.updater.session/get-session db sid
          :examples $ []
          :schema $ quote $ Fn schema/Database Number (-> String)
        'touch-working $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn touch-working (db id sid op-id op-time)
            let
                user $ get-user db sid
              match
                get (:working-tasks user) id
                (:some task)
                  put-user db sid $ struct-with user $ :working-tasks
                    assoc (:working-tasks user) id $ struct-with task $ :time op-time
                (:none) db
          :examples $ []
          :schema $ quote $ Fn schema/Database String Number String Number (-> schema/Database)
        'update-text $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn update-text (db edit sid op-id op-time)
            let
                user $ get-user db sid
                tasks $ group-tasks user $ :group edit
              match
                get tasks $ :id edit
                (:some task)
                  let
                      changed $ struct-with task
                        :text $ :text edit
                        :time $ :time edit
                    put-user db sid $ with-tasks user (:group edit)
                      assoc tasks (:id edit) changed
                (:none) (app.updater.session/add-message db sid op-id "|No such task")
          :examples $ []
          :schema $ quote $ Fn schema/Database schema/EditTask Number String Number (-> schema/Database)
        'with-tasks $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn with-tasks (user group tasks)
            match group
              (:working)
                struct-with user $ :working-tasks tasks
              (:pending)
                struct-with user $ :pending-tasks tasks
              (:done)
                struct-with user $ :done-tasks tasks
          :examples $ []
          :schema $ quote $ Fn schema/User schema/TaskGroup (Map String schema/Task) (-> schema/User)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.updater.task
          :require
            medley.core :refer $ dissoc-in
            app.schema :as schema
    'app.updater.user $ %{} 'FileEntry
      :defs $ {}
        'log-in $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn log-in (db credentials sid op-id op-time)
            let
                username $ :username credentials
                password $ :password credentials
                maybe-user $ find
                  &set:to-list $ distinct-values $ :users db
                  fn (user)
                    = username $ :name user
              match maybe-user
                (:some user)
                  if
                    = (md5 password) (:password user)
                    app.updater.session/put-session db sid $ struct-with (app.updater.session/get-session db sid)
                      :user-id $ Some $ :id user
                    app.updater.session/add-message db sid op-id $ str "|Wrong password for " username
                (:none)
                  app.updater.session/add-message db sid op-id $ str "|No user named: " username
          :examples $ []
          :schema $ quote $ Fn schema/Database schema/Credentials Number String Number (-> schema/Database)
        'log-out $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn log-out (db sid op-id op-time)
            app.updater.session/put-session db sid $ struct-with (app.updater.session/get-session db sid) (:user-id None)
          :examples $ []
          :schema $ quote $ Fn schema/Database Number String Number (-> schema/Database)
        'sign-up $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn sign-up (db credentials sid op-id op-time)
            let
                username $ :username credentials
                maybe-user $ find
                  &set:to-list $ distinct-values $ :users db
                  fn (user)
                    = username $ :name user
              match maybe-user
                (:some _user)
                  app.updater.session/add-message db sid op-id $ str "|Name is taken: " username
                (:none)
                  let
                      user $ schema/decode-user $ {} (:id op-id) (:name username) (:nickname username)
                        :password $ md5 $ :password credentials
                        :avatar None
                      session $ app.updater.session/get-session db sid
                      next-db $ struct-with db $ :users
                        assoc (:users db) op-id user
                    app.updater.session/put-session next-db sid $ struct-with session $ :user-id (Some op-id)
          :examples $ []
          :schema $ quote $ Fn schema/Database schema/Credentials Number String Number (-> schema/Database)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.updater.user
          :require
            calcit.std.hash :refer $ md5
            app.schema :as schema
