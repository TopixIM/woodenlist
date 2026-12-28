
{}
  :about "|Machine-generated snapshot. Do not edit directly — changes will be overwritten. Use `calcit query` to inspect and `calcit edit`/`calcit tree` to modify. Run `calcit docs agents --contract` before mutations; use `--full` for first orientation or changed contract digest. Manual edits must follow format and schema conventions, then run `calcit edit format`."
  :package |app
  :entries $ {}
    :default $ {} (:init-fn 'app.client/main!) (:reload-fn 'app.client/reload!) (:target :browser)
      :modules $ []
      :type-slots $ {} $ :dispatch-op 'app.schema/UiOp
    :http $ {} (:init-fn 'app.wasi.http/handle-request) (:mode :native) (:reload-fn 'app.wasi.http/reload!)
      :feature-policy $ {} $ :dynamic :error
      :modules $ []
    :server $ {} (:init-fn 'app.server/main!) (:reload-fn 'app.server/reload!) (:target :native)
      :modules $ []
      :type-slots $ {} $ :dispatch-op 'app.schema/UiOp
    :web $ {} (:init-fn 'app.wasi.web/main!) (:mode :js) (:reload-fn 'app.wasi.web/reload!)
      :feature-policy $ {} $ :dynamic :error
      :modules $ []
      :type-slots $ {} $ :dispatch-op 'app.wasi.web-types/WebOp
  :files $ {}
    'app.client $ %{} 'FileEntry
      :defs $ {}
        '*states $ %{} 'CodeEntry
          :code $ quote $ defref *states
            {} $ :states $ assert-type
              {} $ :cursor $ []
              , respo.schema/StateValue
          :schema $ quote $ Ref (Map Tag respo.schema/StateValue)
        '*store $ %{} 'CodeEntry
          :code $ quote $ defref *store (app.schema/ConnectionState :initial)
          :schema $ quote $ Ref schema/ClientStore
        'connect! $ %{} 'CodeEntry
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
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'dispatch! $ %{} 'CodeEntry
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
          :schema $ quote $ Fn schema/UiOp (-> Unit) (:features :io :js-ffi :state)
        'main! $ %{} 'CodeEntry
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
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'mount-target $ %{} 'CodeEntry
          :code $ quote $ defn mount-target ()
            .unwrap $ respo.ffi.browser/query-selector |.app
          :schema $ quote $ Fn (-> respo.dom/DomElement) (:features :js-ffi)
        'on-server-data $ %{} 'CodeEntry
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
          :schema $ quote $ Fn EdnValue (-> Unit) (:features :io :js-ffi :state)
        'reload! $ %{} 'CodeEntry
          :code $ quote $ defn reload! ()
            let
                show-hud! $ js-cast hud! $ Fn String (JsNullish String) (-> Unit) (:features :js-ffi)
              if
                or
                  .some? $ js-nullish->option client-errors
                  .some? $ js-nullish->option server-errors
                show-hud! |error $ str client-errors &newline server-errors
                do (show-hud! |inactive |) (clear-cache!) (render-app!) (println "|Code updated.")
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'render-app! $ %{} 'CodeEntry
          :code $ quote $ defn render-app! ()
            render! (mount-target)
              comp-container
                .unwrap-or (get @*states :states)
                  assert-type ({}) respo.schema/StateValue
                , @*store
              , dispatch!
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'simulate-login! $ %{} 'CodeEntry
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
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.client $ :require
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
        'comp-container $ %{} 'CodeEntry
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
          :schema $ quote $ Fn respo.schema/StateValue app.schema/ClientStore (-> respo.schema/Component) (:features :io :state)
        'comp-offline $ %{} 'CodeEntry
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
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn *dispatch-op $ -> Unit
                      -> Unit
                    d! $ app.schema/UiOp :effect/connect
                    , &unit
                <>
                  if (= state :offline) "|Socket broken, click to retry" |Loading...
                  {} (:font-family ui/font-fancy) (:font-size 24)
          :schema $ quote $ Fn Tag (-> respo.schema/Component)
        'comp-status-color $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-status-color (color)
            div $ {} (:class-name css-status-color)
              :style $ match color
                (:some value)
                  {} $ :background-color value
                (:none) ({})
          :schema $ quote $ Fn (Option String) (-> respo.schema/Component)
        'css-status-color $ %{} 'CodeEntry
          :code $ quote $ defstyle css-status-color
            {} $ |$0 $ {} (:height 16) (:width 16) (:position :absolute) (:border-radius |8px) (:top 8) (:right 8) (:transition-duration |300ms)
          :schema $ quote String
        'style-body $ %{} 'CodeEntry
          :code $ quote $ def style-body
            {} $ :padding "|8px 16px"
          :schema $ quote $ Map Tag String
        'style-debugger $ %{} 'CodeEntry
          :code $ quote $ def style-debugger
            {} (:bottom 8) (:right 8) (:max-width |100%) (:margin 0)
          :schema $ quote $ Map Tag respo.schema/CssValue
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.container $ :require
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
        'DayjsHost $ %{} 'CodeEntry
          :code $ quote $ deftrait DayjsHost
            .format $ Fn app.comp.done-tasks/DayjsHost String $ -> String
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'comp-done-task $ %{} 'CodeEntry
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
                    &{} :size 14 :color (hsl 0 0 50) :style $ &{} :cursor :pointer
                    fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn *dispatch-op (-> Unit) (:features :io :state)
                        -> Unit
                        :features :io :js-ffi :state
                      .show remove-plugin d! $ fn ()
                        fn-type $ Fn (-> Unit) (:features :io :state)
                        d! $ app.schema/UiOp :task/remove-done $ :id task
                        , &unit
                      , &unit
                  , None
                if editing?
                  Some $ div
                    {}
                      :style $ {} $ :cursor :pointer
                      :on-click $ fn (e d!)
                        fn-type $ Fn respo.schema/RespoEvent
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
          :schema $ quote $ Fn respo.schema/States app.schema/Task Bool (-> respo.schema/Component) (:features :io :js-ffi :state)
        'comp-done-tasks $ %{} 'CodeEntry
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
                            fn-type $ Fn respo.schema/RespoEvent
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
                          fn-type $ Fn respo.schema/RespoEvent
                            Fn *dispatch-op $ -> Unit
                            -> Unit
                            :features :js-ffi
                          d! $ app.schema/UiOp :states cursor $ app.schema/done-tasks-state->value
                            assoc state :editing? $ not $ :editing? state
                          , &unit
                      a $ {} (:class-name css/link) (:inner-text |Edit)
                        :on-click $ fn (e d!)
                          fn-type $ Fn respo.schema/RespoEvent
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
                        :on-click $ fn (e d!)
                          d! $ app.schema/UiOp :task/clear-done
                      <> |Clear
                space-y 240
          :schema $ quote $ Fn respo.schema/States app.schema/DoneTasksView (-> respo.schema/Component) (:features :io :js-ffi :state)
        'css-done-content $ %{} 'CodeEntry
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
          :schema $ quote String
        'format-day $ %{} 'CodeEntry
          :code $ quote $ defn format-day (time)
            let
                make-dayjs $ js-cast dayjs $ Fn Number (-> app.comp.done-tasks/DayjsHost) (:features :js-ffi)
                value $ make-dayjs time
              .format value |DD
          :schema $ quote $ Fn Number (-> String) (:features :js-ffi)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.done-tasks $ :require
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
        'MenuPayload $ %{} 'CodeEntry
          :code $ quote $ defenum MenuPayload (:item app.schema/StateKey String) (:close)
          :schema $ quote EnumDef
        'RegExpHost $ %{} 'CodeEntry
          :code $ quote $ deftrait RegExpHost
            .test $ Fn app.comp.home/RegExpHost String $ -> Bool
            .exec $ Fn app.comp.home/RegExpHost String $ -> (JsNullish app.comp.home/RegExpMatchHost)
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'RegExpMatchHost $ %{} 'CodeEntry
          :code $ quote $ deftrait RegExpMatchHost
            .at $ Fn app.comp.home/RegExpMatchHost Number $ -> String
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'comp-home $ %{} 'CodeEntry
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
                    &{} :size 14 :color (hsl 0 0 50) :style $ &{} :cursor :pointer
                    fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn *dispatch-op (-> Unit) (:features :io :state)
                        -> Unit
                        :features :io :js-ffi :state
                      .show create-plugin d! $ fn (result)
                        fn-type $ Fn String (-> Unit) (:features :io :state)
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
                        fn-type $ Fn respo.schema/RespoEvent
                          Fn *dispatch-op $ -> Unit
                          -> Unit
                          :features :js-ffi
                        .show create-plugin d! $ fn (result)
                          fn-type $ Fn String $ -> Unit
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
          :schema $ quote $ Fn respo.schema/States (Map String app.schema/Task) (-> respo.schema/Component) (:features :io :js-ffi :state)
        'comp-task $ %{} 'CodeEntry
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
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn *dispatch-op $ -> Unit
                      -> Unit
                      :features :js-ffi
                    d! $ app.schema/UiOp :states cursor $ app.schema/task-card-state->value (assoc state :show-menu? true)
                    , &unit
                  :draggable true
                  :on $ {} $ :dragend
                    fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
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
                    d! $ app.schema/UiOp :states cursor $ app.schema/task-card-state->value (assoc state :show-menu? false)
                    , &unit
                  fn (item d!)
                    fn-type $ Fn (JsNullish respo-alerts.schema/MenuItem)
                      Fn *dispatch-op (-> Unit) (:features :io :state)
                      -> Unit
                      :features :io :js-ffi :state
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
                            fn-type $ Fn String (-> Unit) (:features :io :state)
                            d! $ app.schema/UiOp :task/update-text $ {}
                              :id $ :id task
                              :text text
                              :group :working-tasks
                              :time $ unix-time-ms
                            , &unit
                        :remove $ do
                          d! $ app.schema/UiOp :states cursor $ app.schema/task-card-state->value new-state
                          .show remove-plugin d! $ fn ()
                            fn-type $ Fn (-> Unit) (:features :io :state)
                            d! $ app.schema/UiOp :task/remove-working $ :id task
                            , &unit
                        :touch $ do
                          d! $ app.schema/UiOp :task/touch-working $ :id task
                          d! $ app.schema/UiOp :states cursor $ app.schema/task-card-state->value new-state
                        :open $ do
                          js/window.open $ first-match (:text task) url-pattern
                          d! $ app.schema/UiOp :states cursor $ app.schema/task-card-state->value new-state
                        :close $ d! $ app.schema/UiOp :states cursor (app.schema/task-card-state->value new-state)
                        _ &unit
                    , &unit
                .render remove-plugin
                .render update-plugin
          :schema $ quote $ Fn respo.schema/States app.schema/Task Number (-> respo.schema/Component) (:features :io :js-ffi :state)
        'css-item $ %{} 'CodeEntry
          :code $ quote $ defstyle css-item
            {} $ |$0 $ {} (:line-height |32px) (:margin "|8px 0px") (:position :absolute) (:width |100%) (:transition-duration |300ms) (:white-space :nowrap) (:line-height |32px) (:height |32px) (:max-width 480)
              :background-color $ hsl 0 0 94
              :padding "|0 8px"
          :schema $ quote String
        'first-match $ %{} 'CodeEntry
          :code $ quote $ defn first-match (text pattern)
            let
                result $ .exec pattern text
              match (js-nullish->option result)
                (:some matched) (.at matched 0)
                (:none) |
          :schema $ quote $ Fn String RegExpHost (-> String) (:features :js-ffi)
        'http-pattern $ %{} 'CodeEntry
          :code $ quote $ def http-pattern (make-regexp |https?://)
          :schema $ quote RegExpHost
        'make-regexp $ %{} 'CodeEntry
          :code $ quote $ defn make-regexp (pattern)
            js-cast (calcit.js/new js/RegExp pattern) 'app.comp.home/RegExpHost
          :schema $ quote $ Fn String (-> RegExpHost) (:features :js-ffi)
        'menu-selection $ %{} 'CodeEntry
          :code $ quote $ defn menu-selection (item)
            match (try-decode-map-as item MenuPayload)
              (:ok payload)
                match payload
                  (:item value _)
                    match (try-decode-map-as value Tag)
                      (:ok tag) tag
                      (:err _) :unselected
                  (:close) :close
              (:err _) :close
          :schema $ quote $ Fn Input (-> Tag) (:generics Input) (:open :decode)
          :tests $ [] $ %{} 'TestEntry (:name |modal-menu-payload)
            :code $ quote $ do
              assert= :finish $ menu-selection $ MenuPayload :item :finish |Finish
              assert= :unselected $ menu-selection $ MenuPayload :item |not-a-tag |Other
              assert= :close $ menu-selection $ MenuPayload :close
            :tags $ #{} :unit
        'url-pattern $ %{} 'CodeEntry
          :code $ quote $ def url-pattern (make-regexp |https?://\S+)
          :schema $ quote RegExpHost
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.home $ :require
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
        'comp-login $ %{} 'CodeEntry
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
                          fn-type $ Fn respo.schema/RespoEvent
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
                          fn-type $ Fn respo.schema/RespoEvent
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
          :schema $ quote $ Fn respo.schema/States (-> respo.schema/Component) (:features :state)
        'on-submit $ %{} 'CodeEntry
          :code $ quote $ defn on-submit (username password signup?)
            fn (e dispatch!)
              if signup?
                dispatch! $ app.schema/UiOp :user/sign-up $ [] username password
                dispatch! $ app.schema/UiOp :user/log-in $ [] username password
              js-ffi.browser/storage-set! (:storage-key config/site)
                format-cirru-edn $ [] username password
              , &unit
          :schema $ quote $ Fn String String Bool
            -> $ Fn respo.schema/RespoEvent
              Fn *dispatch-op $ -> Unit
              -> Unit
              :features :js-ffi
            :features :js-ffi
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.login $ :require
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
        'comp-pending $ %{} 'CodeEntry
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
          :schema $ quote $ Fn respo.schema/States (Map String app.schema/Task) (-> respo.schema/Component) (:features :io :js-ffi :state)
        'comp-task $ %{} 'CodeEntry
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
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn *dispatch-op $ -> Unit
                        -> Unit
                        :features :io :js-ffi :state
                      let
                          now $ unix-time-ms
                        .show update-plugin d! $ fn (result)
                          fn-type $ Fn String $ -> Unit
                          d! $ app.schema/UiOp :task/update-text $ {}
                            :id $ :id task
                            :text result
                            :group :pending-tasks
                            :time now
                          , &unit
                      , &unit
                space-x 16
                div
                  {}
                    :style $ {} $ :cursor :pointer
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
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
          :schema $ quote $ Fn respo.schema/States app.schema/Task (-> respo.schema/Component) (:features :io :js-ffi :state)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.pending $ :require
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
        'comp-profile $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-profile (display-name members)
            div
              {} (:class-name css/flex)
                :style $ {} $ :padding 16
              div
                {} (:class-name css/font-fancy)
                  :style $ {} (:font-size 32) (:font-weight 100)
                <> $ str "|Hello! " $ match display-name
                  (:some value) value
                  (:none) |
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
                      fn-type $ Fn respo.schema/RespoEvent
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
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn *dispatch-op $ -> Unit
                        -> Unit
                        :features :js-ffi
                      dispatch! $ app.schema/UiOp :user/log-out
                      js-ffi.browser/storage-remove! $ :storage-key config/site
                      , &unit
                  <> "|Log out"
          :schema $ quote $ Fn (Option String) (Map Number String) (-> respo.schema/Component) (:features :io :js-ffi)
        'css-member-label $ %{} 'CodeEntry
          :code $ quote $ defstyle css-member-label
            {} $ |$0 $ {} (:padding "|0 8px")
              :border $ str "|1px solid " $ hsl 0 0 80
              :border-radius |16px
              :margin "|0 4px"
          :schema $ quote String
        'style-trigger $ %{} 'CodeEntry
          :code $ quote $ def style-trigger
            {} (:font-size 14) (:cursor :pointer)
              :background-color $ hsl 200 100 84
              :color :white
              :padding "|0 8px"
          :schema $ quote $ Map Tag respo.schema/CssValue
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.profile $ :require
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
        'comp-sidebar $ %{} 'CodeEntry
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
                        fn-type $ Fn respo.schema/RespoEvent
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
                        fn-type $ Fn respo.schema/RespoEvent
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
                        fn-type $ Fn respo.schema/RespoEvent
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
                        fn-type $ Fn respo.schema/RespoEvent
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
          :schema $ quote $ Fn (Option app.schema/ViewRouter) Bool (Option app.schema/ViewNumbers) (-> respo.schema/Component)
        'css-entry $ %{} 'CodeEntry
          :code $ quote $ defstyle css-entry
            {} $ |$0 $ {} (:cursor :pointer)
              :color $ hsl 0 0 80
              :align-items :center
              :height 40
              :margin-right 24
          :schema $ quote String
        'css-icon $ %{} 'CodeEntry
          :code $ quote $ defstyle css-icon
            {} $ |$0 $ merge ui/center
              {} $ :width 24
          :schema $ quote String
        'style-count $ %{} 'CodeEntry
          :code $ quote $ def style-count
            decode-map-as
              merge ui/center $ {} (:min-width 20) (:font-size 14)
              Map Tag respo.schema/CssValue
          :schema $ quote $ Map Tag respo.schema/CssValue
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.sidebar $ :require
          respo-ui.core :refer $ hsl
          respo-ui.core :as ui
          respo-ui.css :as css
          respo.css :refer $ defstyle
          respo.core :refer $ defcomp <> span div
          feather.core :refer $ comp-i
          app.config :as config
    'app.config $ %{} 'FileEntry
      :defs $ {}
        'SiteConfig $ %{} 'CodeEntry
          :code $ quote $ defstruct SiteConfig (:port Number) (:title String) (:icon String) (:server-folder String) (:theme String) (:storage-key String) (:storage-file String)
          :schema $ quote StructDef
        'dev? $ %{} 'CodeEntry
          :code $ quote $ def dev?
            = |dev $ .unwrap-or (get-env |mode) |release
          :schema $ quote Bool
        'site $ %{} 'CodeEntry
          :code $ quote $ def site
            SiteConfig :port 11000 :title |Woodenlist :icon |http://cdn.tiye.me/logo/woodenlist.png :server-folder |tiye.me:servers/woodenlist :theme |#4DB386 :storage-key |woodenlist-storage :storage-file |woodenlist.cirru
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
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.config
    'app.schema $ %{} 'FileEntry
      :defs $ {}
        'ClientSnapshot $ %{} 'CodeEntry
          :code $ quote $ defstruct ClientSnapshot (:wire recollect.edn-diff/TwigVal) (:view app.schema/ClientView)
          :schema $ quote StructDef
        'ClientStore $ %{} 'CodeEntry
          :code $ quote $ defunion ClientStore app.schema/ConnectionState app.schema/ClientSnapshot
          :schema $ quote UnionDef
        'ClientView $ %{} 'CodeEntry
          :code $ quote $ defstruct ClientView (:logged-in? Bool) (:reel-length Number)
            :user-name $ Option String
            :router $ Option app.schema/ViewRouter
            :numbers $ Option app.schema/ViewNumbers
            :color $ Option String
            :messages $ Map String app.schema/DataValue
          :schema $ quote StructDef
        'ConnectionState $ %{} 'CodeEntry
          :code $ quote $ defenum ConnectionState (:initial) (:offline)
          :schema $ quote EnumDef
        'Credentials $ %{} 'CodeEntry
          :code $ quote $ defstruct Credentials (:username String) (:password String)
          :schema $ quote StructDef
        'DataValue $ %{} 'CodeEntry
          :code $ quote $ defunion DataValue Bool Number String Tag (Option Unit) (List app.schema/DataValue) (Map app.schema/DataValue app.schema/DataValue)
          :schema $ quote UnionDef
        'Database $ %{} 'CodeEntry
          :code $ quote $ defstruct Database
            :users $ Map String app.schema/User
            :sessions $ Map Number app.schema/Session
            :extra $ Map Tag app.schema/DataValue
          :schema $ quote StructDef
        'DoneTasksState $ %{} 'CodeEntry
          :code $ quote $ defstruct DoneTasksState (:editing? Bool)
          :schema $ quote StructDef
        'DoneTasksView $ %{} 'CodeEntry
          :code $ quote $ defstruct DoneTasksView (:cursor String)
            :months $ List String
            :tasks $ Map String app.schema/Task
          :schema $ quote StructDef
        'EditTask $ %{} 'CodeEntry
          :code $ quote $ defstruct EditTask (:id String) (:group app.schema/TaskGroup) (:text String) (:time Number)
          :schema $ quote StructDef
        'LoginState $ %{} 'CodeEntry
          :code $ quote $ defstruct LoginState (:username String) (:password String)
          :schema $ quote StructDef
        'MoveTask $ %{} 'CodeEntry
          :code $ quote $ defstruct MoveTask (:id String) (:from app.schema/TaskGroup) (:to app.schema/TaskGroup)
          :schema $ quote StructDef
        'ServerEffect $ %{} 'CodeEntry
          :code $ quote $ defenum ServerEffect (:persist) (:ping)
          :schema $ quote EnumDef
        'ServerInput $ %{} 'CodeEntry
          :code $ quote $ defunion ServerInput app.schema/ServerOp app.schema/ServerEffect
          :schema $ quote UnionDef
        'ServerOp $ %{} 'CodeEntry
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
          :schema $ quote EnumDef
        'Session $ %{} 'CodeEntry
          :code $ quote $ defstruct Session (:id Number)
            :user-id $ Option String
            :nickname $ Option String
            :router $ Map Tag app.schema/DataValue
            :messages $ Map String app.schema/DataValue
            :extra $ Map Tag app.schema/DataValue
          :schema $ quote StructDef
        'StateKey $ %{} 'CodeEntry
          :doc "|Respo state coordinates retain distinct tag, text and numeric keys."
          :code $ quote $ defunion StateKey Tag String Number
          :schema $ quote UnionDef
        'Task $ %{} 'CodeEntry
          :code $ quote $ defstruct Task (:id String) (:text String) (:time Number)
            :mode $ Option Tag
            :extra $ Map Tag app.schema/DataValue
          :schema $ quote StructDef
        'TaskCardState $ %{} 'CodeEntry
          :code $ quote $ defstruct TaskCardState (:show-menu? Bool) (:show-editor? Bool) (:task-draft String)
          :schema $ quote StructDef
        'TaskGroup $ %{} 'CodeEntry
          :code $ quote $ defenum TaskGroup (:working) (:pending) (:done)
          :schema $ quote EnumDef
        'TaskPosition $ %{} 'CodeEntry
          :code $ quote $ defstruct TaskPosition (:index Number) (:task app.schema/Task)
          :schema $ quote StructDef
        'TaskWireValue $ %{} 'CodeEntry
          :code $ quote $ defunion TaskWireValue String Tag Number
          :schema $ quote UnionDef
        'UiOp $ %{} 'CodeEntry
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
          :schema $ quote EnumDef
          :tests $ [] $ %{} 'TestEntry (:name |ui-wire-roundtrip)
            :code $ quote $ let
                creds $ [] |alice |secret
                msg $ {} $ :id |message-1
              assert=
                format-cirru-edn $ [] :task/create |hello
                format-cirru-edn $ ui-op-to-wire $ UiOp :task/create |hello
              assert=
                format-cirru-edn $ [] :user/log-in creds
                format-cirru-edn $ ui-op-to-wire $ UiOp :user/log-in creds
              assert=
                format-cirru-edn $ [] :task/move-task $ {} (:id |task-1) (:from :working-tasks) (:to :done-tasks)
                format-cirru-edn $ ui-op-to-wire $ UiOp :task/move-task
                  {} (:id |task-1) (:from :working-tasks) (:to :done-tasks)
              assert=
                format-cirru-edn $ [] :task/update-text $ {} (:id |task-1) (:text |updated) (:group :working-tasks) (:time 1234)
                format-cirru-edn $ ui-op-to-wire $ UiOp :task/update-text
                  {} (:id |task-1) (:text |updated) (:group :working-tasks) (:time 1234)
              assert=
                format-cirru-edn $ [] :session/remove-message msg
                format-cirru-edn $ ui-op-to-wire $ UiOp :session/remove-message msg
              assert=
                format-cirru-edn $ [] :router/change $ {} (:name :done) (:data |2026-11)
                format-cirru-edn $ ui-op-to-wire $ UiOp :router/change
                  {} (:name :done) (:data |2026-11)
              assert=
                Some $ ServerOp :task/create |hello
                parse-server-input $ format-cirru-edn $ ui-op-to-wire (UiOp :task/create |hello)
            :tags $ #{} :unit
        'User $ %{} 'CodeEntry
          :code $ quote $ defstruct User (:id String) (:name String) (:password String)
            :nickname $ Option String
            :avatar $ Option String
            :working-tasks $ Map String app.schema/Task
            :pending-tasks $ Map String app.schema/Task
            :done-tasks $ Map String app.schema/Task
            :extra $ Map Tag app.schema/DataValue
          :schema $ quote StructDef
        'ViewNumbers $ %{} 'CodeEntry
          :code $ quote $ defstruct ViewNumbers (:working Number) (:pending Number) (:done Number) (:sessions Number)
          :schema $ quote StructDef
        'ViewRouter $ %{} 'CodeEntry
          :code $ quote $ defenum ViewRouter
            :home $ Map String app.schema/Task
            :pending $ Map String app.schema/Task
            :done app.schema/DoneTasksView
            :profile $ Map Number String
            :unknown Tag $ Map Tag app.schema/DataValue
          :schema $ quote EnumDef
        'assoc-wire-field $ %{} 'CodeEntry
          :doc "|Keep the original explicit nil field in persisted and WebSocket maps."
          :code $ quote $ defn assoc-wire-field (fields field value)
            match value
              (:some present) (assoc fields field present)
              (:none) (assoc fields field None)
          :schema $ quote $ Fn (Map Tag DataValue) Tag (Option DataValue)
            -> $ Map Tag DataValue
        'data-value->twig-key $ %{} 'CodeEntry
          :code $ quote $ defn data-value->twig-key (k)
            match k
              (Tag t)
                recollect.edn-diff/TwigKey :tag $ to-string t
              (String s) (recollect.edn-diff/TwigKey :string s)
              (Number n) (recollect.edn-diff/TwigKey :number n)
              _ $ recollect.edn-diff/TwigKey :string $ format-cirru-edn k
          :schema $ quote $ Fn DataValue (-> recollect.edn-diff/TwigKey)
        'data-value->twig-val $ %{} 'CodeEntry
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
                    fn-type $ Fn (Tuple DataValue DataValue) (-> recollect.edn-diff/TwigEntry)
                    recollect.edn-diff/TwigEntry :key
                      data-value->twig-key $ nth pair 0
                      , :val $ data-value->twig-val $ nth pair 1
          :schema $ quote $ Fn DataValue (-> recollect.edn-diff/TwigVal)
        'database $ %{} 'CodeEntry
          :code $ quote $ def database
            {}
              :sessions $ {}
              :users $ {}
          :schema $ quote $ Map Tag DataValue
        'database-to-wire $ %{} 'CodeEntry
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
          :schema $ quote $ Fn Database
            -> $ Map Tag DataValue
        'decode-client-view $ %{} 'CodeEntry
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
                    decode-optional-field user-fields :name $ fn (value) (decode-map-as value 'String)
                    , :color $ decode-optional-field fields :color $ fn (value) (decode-map-as value 'String)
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
        'decode-credentials $ %{} 'CodeEntry
          :code $ quote $ defn decode-credentials (raw)
            match
              try-decode-map-as raw $ List String
              (:ok values)
                do
                  if
                    not= 2 $ .len values
                    raise |Expected-two-credential-strings
                  Credentials :username
                    .unwrap $ nth values 0
                    , :password $ .unwrap $ nth values 1
              (:err _)
                match (try-struct->map raw)
                  (:some m) (decode-map-as m 'app.schema/Credentials)
                  (:none) (decode-map-as raw 'app.schema/Credentials)
          :schema $ quote $ Fn Input (-> Credentials) (:generics Input) (:open :decode)
        'decode-database $ %{} 'CodeEntry
          :code $ quote $ defn decode-database (raw)
            let
                fields $ merge database $ normalize-tag-map raw
              Database :users (decode-nullable-field fields :users decode-users) :sessions (decode-nullable-field fields :sessions decode-sessions) :extra $ -> fields (dissoc :users) (dissoc :sessions)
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
        'decode-done-tasks-view $ %{} 'CodeEntry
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
          :schema $ quote $ Fn Input (-> DoneTasksView) (:generics Input)
        'decode-edit-task $ %{} 'CodeEntry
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
          :schema $ quote $ Fn Input (-> EditTask) (:generics Input) (:open :decode)
        'decode-move-task $ %{} 'CodeEntry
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
          :schema $ quote $ Fn Input (-> MoveTask) (:generics Input) (:open :decode)
        'decode-nullable-field $ %{} 'CodeEntry
          :code $ quote $ defn decode-nullable-field (fields field decoder)
            match (get fields field)
              (:some value) (decoder value)
              (:none)
                decoder $ {}
          :schema $ quote $ Fn (Map K DataValue) K
            Fn DataValue $ -> T
            -> T
            :generics K T
        'decode-optional-field $ %{} 'CodeEntry
          :code $ quote $ defn decode-optional-field (fields field decoder)
            match (get fields field)
              (:some value)
                match
                  try-decode-map-as value $ Option Unit
                  (:ok _) None
                  (:err _)
                    Some $ decoder value
              (:none) None
          :schema $ quote $ Fn (Map Tag Field) Tag
            Fn Field $ -> T
            -> $ Option T
            :generics Field T
        'decode-session $ %{} 'CodeEntry
          :code $ quote $ defn decode-session (raw)
            let
                fields $ merge session $ normalize-tag-map raw
              Session :id
                decode-map-as
                  .unwrap $ get fields :id
                  , 'Number
                , :user-id
                  decode-optional-field fields :user-id $ fn (value) (decode-map-as value 'String)
                  , :nickname
                    decode-optional-field fields :nickname $ fn (value) (decode-map-as value 'String)
                    , :router
                      decode-nullable-field fields :router $ fn (value)
                        decode-map-as value $ Map Tag app.schema/DataValue
                      , :messages
                        decode-nullable-field fields :messages $ fn (value)
                          decode-map-as value $ Map String app.schema/DataValue
                        , :extra $ -> fields (dissoc :id) (dissoc :user-id) (dissoc :nickname) (dissoc :router) (dissoc :messages)
          :schema $ quote $ Fn Input (-> Session) (:generics Input)
        'decode-sessions $ %{} 'CodeEntry
          :code $ quote $ defn decode-sessions (raw)
            filter-map-kv
              decode-map-as raw $ Map Number app.schema/DataValue
              fn (key value)
                fn-type $ Fn Number DataValue $ -> (MapEntryDecision Number Session)
                MapEntryDecision :keep key $ decode-session value
          :schema $ quote $ Fn Input
            -> $ Map Number Session
            :generics Input
        'decode-task $ %{} 'CodeEntry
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
                      decode-optional-field fields :mode $ fn (v) (decode-map-as v 'Tag)
                      , :extra $ -> fields (dissoc :id) (dissoc :text) (dissoc :time) (dissoc :mode)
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
        'decode-task-group $ %{} 'CodeEntry
          :code $ quote $ defn decode-task-group (raw)
            match (try-decode-map-as raw TaskGroup)
              (:ok group) group
              (:err _)
                match (decode-map-as raw 'Tag)
                  :working-tasks $ TaskGroup :working
                  :pending-tasks $ TaskGroup :pending
                  :done-tasks $ TaskGroup :done
                  _ $ raise |Unknown-task-group
          :schema $ quote $ Fn Input (-> TaskGroup) (:generics Input) (:open :decode)
        'decode-tasks $ %{} 'CodeEntry
          :code $ quote $ defn decode-tasks (raw)
            filter-map-kv (normalize-string-map raw)
              fn (id value)
                fn-type $ Fn String DataValue $ -> (MapEntryDecision String Task)
                MapEntryDecision :keep id $ decode-task value
          :schema $ quote $ Fn Input
            -> $ Map String Task
            :generics Input
        'decode-user $ %{} 'CodeEntry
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
                      decode-optional-field fields :nickname $ fn (value) (decode-map-as value 'String)
                      , :avatar
                        decode-optional-field fields :avatar $ fn (value) (decode-map-as value 'String)
                        , :working-tasks (decode-nullable-field task-fields :working-tasks decode-tasks) :pending-tasks (decode-nullable-field task-fields :pending-tasks decode-tasks) :done-tasks (decode-nullable-field task-fields :done-tasks decode-tasks) :extra $ -> fields (dissoc :id) (dissoc :name) (dissoc :password) (dissoc :nickname) (dissoc :avatar) (dissoc :working-tasks) (dissoc :pending-tasks) (dissoc :done-tasks)
          :schema $ quote $ Fn Input (-> User) (:generics Input)
        'decode-users $ %{} 'CodeEntry
          :code $ quote $ defn decode-users (raw)
            filter-map-kv (normalize-string-map raw)
              fn (key value)
                fn-type $ Fn String DataValue $ -> (MapEntryDecision String User)
                MapEntryDecision :keep key $ decode-user value
          :schema $ quote $ Fn Input
            -> $ Map String User
            :generics Input
        'decode-view-numbers $ %{} 'CodeEntry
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
          :schema $ quote $ Fn Input (-> ViewNumbers) (:generics Input)
        'decode-view-router $ %{} 'CodeEntry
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
          :schema $ quote $ Fn Input (-> ViewRouter) (:generics Input)
        'done-tasks-state->value $ %{} 'CodeEntry
          :code $ quote $ defn done-tasks-state->value (s)
            assert-type
              {} $ :editing? $ :editing? s
              , respo.schema/StateValue
          :schema $ quote $ Fn DoneTasksState (-> respo.schema/StateValue)
        'edn->data-value $ %{} 'CodeEntry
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
                    assoc acc
                      edn->data-value $ nth pair 0
                      edn->data-value $ nth pair 1
          :schema $ quote $ Fn EdnValue (-> DataValue)
        'edn->tag-map $ %{} 'CodeEntry
          :code $ quote $ defn edn->tag-map (v)
            match v
              (:map entries)
                let
                    init $ assert-type ({}) (Map Tag DataValue)
                  foldl (.to-list entries) init $ fn (acc pair)
                    match (nth pair 0)
                      (:tag t)
                        assoc acc (to-tag t)
                          edn->data-value $ nth pair 1
                      _ acc
              _ $ assert-type ({}) (Map Tag DataValue)
          :schema $ quote $ Fn EdnValue
            -> $ Map Tag DataValue
        'login-state->value $ %{} 'CodeEntry
          :code $ quote $ defn login-state->value (s)
            assert-type
              {}
                :username $ :username s
                :password $ :password s
              , respo.schema/StateValue
          :schema $ quote $ Fn LoginState (-> respo.schema/StateValue)
        'normalize-string-map $ %{} 'CodeEntry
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
                            match (nth pair 0)
                              (:string s)
                                assoc acc s $ edn->data-value $ nth pair 1
                              _ acc
                      _ $ raise "|Expected string-keyed map"
                  (:err detail)
                    raise $ str "|Failed to decode string map: " detail
          :schema $ quote $ Fn Input
            -> $ Map String DataValue
            :generics Input
        'normalize-tag-map $ %{} 'CodeEntry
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
          :schema $ quote $ Fn Input
            -> $ Map Tag DataValue
            :generics Input
        'parse-server-input $ %{} 'CodeEntry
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
          :schema $ quote $ Fn String
            -> $ Option ServerInput
        'read-done-tasks-state $ %{} 'CodeEntry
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
          :schema $ quote $ Fn Input (-> DoneTasksState) (:generics Input)
        'read-login-state $ %{} 'CodeEntry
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
          :schema $ quote $ Fn Input (-> LoginState) (:generics Input)
        'read-task-card-state $ %{} 'CodeEntry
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
          :schema $ quote $ Fn Input String (-> TaskCardState) (:generics Input)
        'session $ %{} 'CodeEntry
          :code $ quote $ def session
            {} (:user-id None) (:id None) (:nickname None)
              :router $ {} (:name :home) (:data None)
              :messages $ {}
          :schema $ quote $ Map Tag DataValue
        'session-to-wire $ %{} 'CodeEntry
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
          :schema $ quote $ Fn Session
            -> $ Map Tag DataValue
        'sorted-task-values $ %{} 'CodeEntry
          :code $ quote $ defn sorted-task-values (tasks)
            ->
              map-list-kv tasks $ fn (id task) task
              .sort-by $ fn (task)
                negate $ :time task
          :schema $ quote $ Fn (Map String Task)
            -> $ List Task
        'task-card-state->value $ %{} 'CodeEntry
          :code $ quote $ defn task-card-state->value (s)
            assert-type
              {}
                :show-menu? $ :show-menu? s
                :show-editor? $ :show-editor? s
                :task-draft $ :task-draft s
              , respo.schema/StateValue
          :schema $ quote $ Fn TaskCardState (-> respo.schema/StateValue)
        'task-to-wire $ %{} 'CodeEntry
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
          :schema $ quote $ Fn Task
            -> $ Map Tag DataValue
        'tasks-to-wire $ %{} 'CodeEntry
          :code $ quote $ defn tasks-to-wire (tasks)
            filter-map-kv tasks $ fn (id task)
              MapEntryDecision :keep id $ task-to-wire task
          :schema $ quote $ Fn (Map String Task)
            -> $ Map String $ Map Tag DataValue
        'twig-key->data-value $ %{} 'CodeEntry
          :code $ quote $ defn twig-key->data-value (k)
            match k
              (:tag t) (to-tag t)
              (:string s) s
              (:number n) n
          :schema $ quote $ Fn recollect.edn-diff/TwigKey (-> DataValue)
        'twig-val->data-value $ %{} 'CodeEntry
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
                    assoc acc
                      twig-key->data-value $ :key entry
                      twig-val->data-value $ :val entry
          :schema $ quote $ Fn recollect.edn-diff/TwigVal (-> DataValue)
        'twig-val->tag-map $ %{} 'CodeEntry
          :code $ quote $ defn twig-val->tag-map (v)
            match v
              (:map entries)
                let
                    init $ assert-type ({}) (Map Tag DataValue)
                  foldl entries init $ fn (acc entry)
                    match (:key entry)
                      (:tag t)
                        assoc acc (to-tag t)
                          twig-val->data-value $ :val entry
                      _ acc
              _ $ assert-type ({}) (Map Tag DataValue)
          :schema $ quote $ Fn recollect.edn-diff/TwigVal
            -> $ Map Tag DataValue
        'ui-op-to-wire $ %{} 'CodeEntry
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
          :schema $ quote $ Fn UiOp
            -> $ List DataValue
        'user-to-wire $ %{} 'CodeEntry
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
          :schema $ quote $ Fn User
            -> $ Map Tag DataValue
        'view-route-selected? $ %{} 'CodeEntry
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
          :schema $ quote $ Fn (Option ViewRouter) Tag (-> Bool)
        'working-task-positions $ %{} 'CodeEntry
          :code $ quote $ defn working-task-positions (tasks)
            -> (sorted-task-values tasks)
              .map-indexed $ fn (idx task) (TaskPosition :index idx :task task)
              .sort-by $ fn (position)
                :id $ :task position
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
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.schema
    'app.server $ %{} 'FileEntry
      :defs $ {}
        '*client-caches $ %{} 'CodeEntry
          :code $ quote $ defref *client-caches ({})
          :schema $ quote $ Ref (Map Number recollect.edn-diff/TwigVal)
        '*initial-db $ %{} 'CodeEntry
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
          :schema $ quote $ Ref schema/Database
        '*reader-reel $ %{} 'CodeEntry
          :code $ quote $ defref *reader-reel @*reel
          :schema $ quote $ Ref (cumulo-reel.core/ReelState schema/Database)
        '*reel $ %{} 'CodeEntry
          :code $ quote $ defref *reel
            cumulo-reel.core/ReelState :base @*initial-db :db @*initial-db :records ([]) :merged? false
          :schema $ quote $ Ref (cumulo-reel.core/ReelState schema/Database)
        'dispatch! $ %{} 'CodeEntry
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
          :schema $ quote $ Fn schema/ServerInput Number (-> Unit) (:features :io :state)
        'get-backup-path! $ %{} 'CodeEntry
          :code $ quote $ defn get-backup-path! ()
            let
                now $ extract-time $ get-time!
              join-path $ [] calcit-dirname |backups
                str $ .unwrap $ get now :month
                str
                  .unwrap $ get now :day
                  , |-snapshot.cirru
          :schema $ quote $ Fn (-> String)
        'main! $ %{} 'CodeEntry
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
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'on-exit! $ %{} 'CodeEntry
          :code $ quote $ defn on-exit! () (persist-db!) (quit! 0)
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'persist-db! $ %{} 'CodeEntry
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
          :schema $ quote $ Fn (-> Unit) (:features :state)
        'reload! $ %{} 'CodeEntry
          :code $ quote $ defn reload! () (println "|Code updated..")
            if (not config/dev?) (raise "|reloading only happens in dev mode")
            reset! *reader-reel @*reel
            sync-clients! @*reader-reel
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'render-loop! $ %{} 'CodeEntry
          :code $ quote $ defn render-loop! ()
            when
              not $ identical? @*reader-reel @*reel
              reset! *reader-reel @*reel
              sync-clients! @*reader-reel
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'run-server! $ %{} 'CodeEntry
          :code $ quote $ defn run-server! (port)
            wss-serve!
              {} $ :port port
              fn (event)
                match event
                  (:connect sid)
                    do
                      dispatch! (schema/ServerOp :session/connect) sid
                      println "|New client."
                  (:message sid msg)
                    let
                        decoded $ schema/parse-server-input msg
                      match decoded
                        (:some input) (dispatch! input sid)
                        (:none) (eprintln "|Invalid or unknown Woodenlist wire operation")
                  (:disconnect sid)
                    do (println "|Client closed!")
                      dispatch! (schema/ServerOp :session/disconnect) sid
                  _ $ eprintln "|unknown data:" event
                , &unit
          :schema $ quote $ Fn Number (-> FfiTask) (:features :io :state)
        'storage-file $ %{} 'CodeEntry
          :code $ quote $ def storage-file
            if (empty? calcit-dirname)
              str calcit-dirname $ :storage-file config/site
              str calcit-dirname |/ $ :storage-file config/site
          :schema $ quote String
        'sync-clients! $ %{} 'CodeEntry
          :code $ quote $ defn sync-clients! (reel)
            let
                reel-length $ .len $ :records reel
              wss-each! $ fn (sid)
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
          :schema $ quote $ Fn (cumulo-reel.core/ReelState schema/Database) (-> Unit) (:features :io :state)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.server $ :require (app.schema :as schema)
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
        'button $ %{} 'CodeEntry
          :code $ quote $ def button
            merge ui/button $ {} $ :border-radius |16px
          :schema $ quote $ Map Tag respo.schema/CssValue
        'link $ %{} 'CodeEntry
          :code $ quote $ def link
            {} (:text-decoration :underline) (:cursor :pointer)
              :color $ hsl 240 80 80
              :font-family ui/font-fancy
          :schema $ quote $ Map Tag respo.schema/CssValue
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.style $ :require
          respo-ui.core :refer $ hsl
          respo-ui.core :as ui
    'app.twig.container $ %{} 'FileEntry
      :defs $ {}
        'twig-container $ %{} 'CodeEntry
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
                          route $ schema/decode-optional-field router :name $ fn (value) (decode-map-as value 'Tag)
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
                                    schema/decode-optional-field router :data $ fn (value) (decode-map-as value String)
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
          :schema $ quote $ Fn schema/Database (Option schema/Session) Number
            -> $ Map Tag schema/DataValue
            :features :io
        'twig-done-tasks $ %{} 'CodeEntry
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
        'twig-members $ %{} 'CodeEntry
          :code $ quote $ defn twig-members (sessions users)
            filter-map-kv sessions $ fn (sid session)
              MapEntryDecision :keep sid $ match (:user-id session)
                (:none) |unknown
                (:some uid)
                  match (get users uid)
                    (:some user) (:name user)
                    (:none) |unknown
          :schema $ quote $ Fn (Map Number schema/Session) (Map String schema/User)
            -> $ Map Number String
        'wrap-format-time $ %{} 'CodeEntry
          :code $ quote $ defn wrap-format-time (stamp format)
            format-time (calcit.std.date/Date0 :date stamp) (Some format)
          :schema $ quote $ Fn Number String (-> String)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.twig.container $ :require
          app.twig.user :refer $ twig-user
          app.schema :as schema
          calcit.std.rand :refer $ rand-hex-color!
          calcit.std.date :refer $ extract-time format-time
    'app.twig.user $ %{} 'FileEntry
      :defs $ {} $ 'twig-user
        %{} 'CodeEntry
          :code $ quote $ defn twig-user (user)
            -> (app.schema/user-to-wire user) (dissoc :password) (dissoc :done-tasks) (dissoc :working-tasks) (dissoc :pending-tasks)
          :schema $ quote $ Fn app.schema/User
            -> $ Map Tag app.schema/DataValue
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.twig.user $ :require
    'app.updater $ %{} 'FileEntry
      :defs $ {} $ 'updater
        %{} 'CodeEntry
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
          :schema $ quote $ Fn app.schema/Database app.schema/ServerOp Number String Number (-> app.schema/Database)
          :tests $ []
            %{} 'TestEntry (:name |account-task-lifecycle-and-real-reel-replay)
              :code $ quote $ let
                  base $ app.schema/decode-database app.schema/database
                  initial $ assert-type (cumulo-reel.core/init-typed-reel base) (cumulo-reel.core/TypedReelState app.schema/Database app.schema/ServerOp Number String)
                  apply-op $ fn (reel action id time)
                    fn-type $ Fn (cumulo-reel.core/TypedReelState app.schema/Database app.schema/ServerOp Number String) app.schema/ServerOp String Number $ -> (cumulo-reel.core/TypedReelState app.schema/Database app.schema/ServerOp Number String)
                    cumulo-reel.core/reel-reducer-pure reel updater (cumulo-reel.core/ReelOp :domain action) 1 id time true
                  step $ fn (reel op id time)
                    fn-type $ Fn (cumulo-reel.core/TypedReelState app.schema/Database app.schema/ServerOp Number String) app.schema/UiOp String Number $ -> (cumulo-reel.core/TypedReelState app.schema/Database app.schema/ServerOp Number String)
                    apply-op reel
                      match
                        .unwrap $ app.schema/parse-server-input $ format-cirru-edn (app.schema/ui-op-to-wire op)
                        (app.schema/ServerOp action) action
                        _ $ raise "|Expected a recordable operation"
                      , id time
                  connected $ apply-op initial (app.schema/ServerOp :session/connect) |connect 0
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
                    fn-type $ Fn (cumulo-reel.core/TypedReelState app.schema/Database app.schema/ServerOp Number String) (-> app.schema/User)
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
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater $ :require (app.updater.session :as session) (app.updater.user :as user) (app.updater.router :as router) (app.updater.task :as task)
    'app.updater.router $ %{} 'FileEntry
      :defs $ {} $ 'change
        %{} 'CodeEntry
          :code $ quote $ defn change (db route sid op-id op-time)
            let
                session $ app.updater.session/get-session db sid
              app.updater.session/put-session db sid $ struct-with session $ :router route
          :schema $ quote $ Fn app.schema/Database (Map Tag app.schema/DataValue) Number String Number (-> app.schema/Database)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater.router
    'app.updater.session $ %{} 'FileEntry
      :defs $ {}
        'add-message $ %{} 'CodeEntry
          :code $ quote $ defn add-message (db sid id text)
            let
                session $ get-session db sid
              put-session db sid $ struct-with session $ :messages
                assoc (:messages session) id $ {} (:id id) (:text text)
          :schema $ quote $ Fn schema/Database Number String String (-> schema/Database)
        'connect $ %{} 'CodeEntry
          :code $ quote $ defn connect (db sid op-id op-time)
            put-session db sid $ schema/decode-session $ assoc schema/session :id sid
          :schema $ quote $ Fn schema/Database Number String Number (-> schema/Database)
        'disconnect $ %{} 'CodeEntry
          :code $ quote $ defn disconnect (db sid op-id op-time)
            struct-with db $ :sessions $ dissoc (:sessions db) sid
          :schema $ quote $ Fn schema/Database Number String Number (-> schema/Database)
        'get-session $ %{} 'CodeEntry
          :code $ quote $ defn get-session (db sid)
            .unwrap $ get (:sessions db) sid
          :schema $ quote $ Fn schema/Database Number (-> schema/Session)
        'put-session $ %{} 'CodeEntry
          :code $ quote $ defn put-session (db sid session)
            struct-with db $ :sessions $ assoc (:sessions db) sid session
          :schema $ quote $ Fn schema/Database Number schema/Session (-> schema/Database)
        'remove-message $ %{} 'CodeEntry
          :code $ quote $ defn remove-message (db id sid op-id op-time)
            let
                session $ get-session db sid
              put-session db sid $ struct-with session $ :messages
                dissoc (:messages session) id
          :schema $ quote $ Fn schema/Database String Number String Number (-> schema/Database)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater.session $ :require (app.schema :as schema)
    'app.updater.task $ %{} 'FileEntry
      :defs $ {}
        'clear-done $ %{} 'CodeEntry
          :code $ quote $ defn clear-done (db sid op-id op-time)
            put-user db sid $ struct-with (get-user db sid)
              :done-tasks $ {}
          :schema $ quote $ Fn schema/Database Number String Number (-> schema/Database)
        'create $ %{} 'CodeEntry
          :code $ quote $ defn create (db text sid op-id op-time)
            let
                user $ get-user db sid
                task $ schema/Task :id op-id :text text :time op-time :mode (Some :working) :extra $ {}
              put-user db sid $ struct-with user $ :working-tasks
                assoc (:working-tasks user) op-id task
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
        'get-user $ %{} 'CodeEntry
          :code $ quote $ defn get-user (db sid)
            .unwrap $ get (:users db) (session-user-id db sid)
          :schema $ quote $ Fn schema/Database Number (-> schema/User)
        'group-tasks $ %{} 'CodeEntry
          :code $ quote $ defn group-tasks (user group)
            match group
              (:working) (:working-tasks user)
              (:pending) (:pending-tasks user)
              (:done) (:done-tasks user)
          :schema $ quote $ Fn schema/User schema/TaskGroup
            -> $ Map String schema/Task
        'move-task $ %{} 'CodeEntry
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
          :schema $ quote $ Fn schema/Database schema/MoveTask Number String Number (-> schema/Database)
        'put-user $ %{} 'CodeEntry
          :code $ quote $ defn put-user (db sid user)
            struct-with db $ :users $ assoc (:users db) (session-user-id db sid) user
          :schema $ quote $ Fn schema/Database Number schema/User (-> schema/Database)
        'remove-done $ %{} 'CodeEntry
          :code $ quote $ defn remove-done (db id sid op-id op-time)
            let
                user $ get-user db sid
              put-user db sid $ struct-with user $ :done-tasks
                dissoc (:done-tasks user) id
          :schema $ quote $ Fn schema/Database String Number String Number (-> schema/Database)
        'remove-working $ %{} 'CodeEntry
          :code $ quote $ defn remove-working (db id sid op-id op-time)
            let
                user $ get-user db sid
              put-user db sid $ struct-with user $ :working-tasks
                dissoc (:working-tasks user) id
          :schema $ quote $ Fn schema/Database String Number String Number (-> schema/Database)
        'session-user-id $ %{} 'CodeEntry
          :code $ quote $ defn session-user-id (db sid)
            .unwrap $ :user-id $ app.updater.session/get-session db sid
          :schema $ quote $ Fn schema/Database Number (-> String)
        'touch-working $ %{} 'CodeEntry
          :code $ quote $ defn touch-working (db id sid op-id op-time)
            let
                user $ get-user db sid
              match
                get (:working-tasks user) id
                (:some task)
                  put-user db sid $ struct-with user $ :working-tasks
                    assoc (:working-tasks user) id $ struct-with task $ :time op-time
                (:none) db
          :schema $ quote $ Fn schema/Database String Number String Number (-> schema/Database)
        'update-text $ %{} 'CodeEntry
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
          :schema $ quote $ Fn schema/Database schema/EditTask Number String Number (-> schema/Database)
        'with-tasks $ %{} 'CodeEntry
          :code $ quote $ defn with-tasks (user group tasks)
            match group
              (:working)
                struct-with user $ :working-tasks tasks
              (:pending)
                struct-with user $ :pending-tasks tasks
              (:done)
                struct-with user $ :done-tasks tasks
          :schema $ quote $ Fn schema/User schema/TaskGroup (Map String schema/Task) (-> schema/User)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater.task $ :require
          medley.core :refer $ dissoc-in
          app.schema :as schema
    'app.updater.user $ %{} 'FileEntry
      :defs $ {}
        'log-in $ %{} 'CodeEntry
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
          :schema $ quote $ Fn schema/Database schema/Credentials Number String Number (-> schema/Database)
        'log-out $ %{} 'CodeEntry
          :code $ quote $ defn log-out (db sid op-id op-time)
            app.updater.session/put-session db sid $ struct-with (app.updater.session/get-session db sid) (:user-id None)
          :schema $ quote $ Fn schema/Database Number String Number (-> schema/Database)
        'sign-up $ %{} 'CodeEntry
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
          :schema $ quote $ Fn schema/Database schema/Credentials Number String Number (-> schema/Database)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater.user $ :require
          calcit.std.hash :refer $ md5
          app.schema :as schema
    'app.wasi.config $ %{} 'FileEntry
      :defs $ {}
        'AppConfig $ %{} 'CodeEntry
          :code $ quote $ defstruct AppConfig (:unionid-token String) (:jwt-secret Buffer) (:session-key Buffer) (:cookie-name String)
            :invite-code $ Option String
            :dev-mode Bool
          :schema $ quote StructDef
        'build-app-config $ %{} 'CodeEntry
          :code $ quote $ defn build-app-config (app-env unionid-tok jwt-sec session-key-raw invite-code)
            fn-type $ Fn (Option String) (Option String) (Option String) (Option String) (Option String)
              -> $ Result AppConfig String
            let
                dev? $ dev-env? app-env
              let?
                  resolved-unid $ resolve-secret unionid-tok dev? |woodenlist-dev-unionid-token-2026 |UNIONID_AUTH_TOKEN
                  resolved-jwt-str $ resolve-secret jwt-sec dev? |woodenlist-dev-jwt-hs256-secret-key-2026! |APP_JWT_SECRET
                  jwt-buf $ let
                      b $ .to-utf8-bytes resolved-jwt-str
                    if
                      < (.len b) 32
                      Result :err "|APP_JWT_SECRET must be at least 32 UTF-8 bytes for HS256"
                      Result :ok b
                  resolved-session-raw $ resolve-secret session-key-raw dev? |0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef |APP_SESSION_KEY
                  session-buf $ parse-session-key resolved-session-raw
                Result :ok $ AppConfig :unionid-token resolved-unid :jwt-secret jwt-buf :session-key session-buf :cookie-name |woodenlist_session :invite-code (non-empty-opt invite-code) :dev-mode dev?
          :tests $ [] $ %{} 'TestEntry (:name |config-fail-closed-and-key-formats)
            :code $ quote $ do
              assert= true $ .err? $ app.wasi.config/build-app-config None None None None None
              assert= true $ .err? $ app.wasi.config/build-app-config (Some |dev) None None (Some |short-key) None
              match
                app.wasi.config/build-app-config (Some |dev) None None None None
                (:err msg) (raise msg)
                (:ok cfg)
                  do
                    assert= true $ :dev-mode cfg
                    assert= |woodenlist_session $ :cookie-name cfg
                    assert= 32 $ .len $ :session-key cfg
                    assert= None $ :invite-code cfg
              match
                app.wasi.config/build-app-config (Some |prod) (Some |unid-tok) (Some |0123456789abcdef0123456789abcdef) (Some |0123456789abcdef0123456789abcdef) (Some |secret-invite)
                (:err msg) (raise msg)
                (:ok cfg)
                  do
                    assert= false $ :dev-mode cfg
                    assert= 32 $ .len $ :session-key cfg
                    assert= (Some |secret-invite) (:invite-code cfg)
            :tags $ #{} :pure
        'dev-env? $ %{} 'CodeEntry $ :code
          quote $ defn dev-env? (env-opt)
            fn-type $ Fn (Option String) (-> Bool)
            match env-opt
              (:none) false
              (:some raw)
                let
                    trimmed $ .trim raw "| "
                  or (= trimmed |dev)
                    or (= trimmed |development) (= trimmed |local)
        'load-app-config $ %{} 'CodeEntry $ :code
          quote $ defn load-app-config ()
            fn-type $ Fn
              -> $ Result AppConfig String
              :features :env :io
            let
                session-key-env $ match
                  non-empty-opt $ get-env |APP_SESSION_KEY
                  (:some v) (Some v)
                  (:none) (get-env |APP_COOKIE_KEY_HEX)
              build-app-config (get-env |APP_ENV) (get-env |UNIONID_AUTH_TOKEN) (get-env |APP_JWT_SECRET) session-key-env $ get-env |APP_INVITE_CODE
        'non-empty-opt $ %{} 'CodeEntry $ :code
          quote $ defn non-empty-opt (opt)
            fn-type $ Fn (Option String)
              -> $ Option String
            match opt
              (:none) None
              (:some raw)
                let
                    trimmed $ .trim raw "| "
                  if (.empty? trimmed) None $ Some trimmed
        'parse-session-key $ %{} 'CodeEntry $ :code
          quote $ defn parse-session-key (raw)
            fn-type $ Fn String $ -> (Result Buffer String)
            if
              = (.len raw) 64
              match (hex->buffer raw)
                (:ok buf)
                  if
                    = (.len buf) 32
                    Result :ok buf
                    Result :err "|APP_SESSION_KEY decoded hex length must be 32 bytes"
                (:err _)
                  Result :err "|APP_SESSION_KEY (64 chars) is not valid hexadecimal"
              let
                  raw-buf $ .to-utf8-bytes raw
                if
                  = (.len raw-buf) 32
                  Result :ok raw-buf
                  Result :err "|APP_SESSION_KEY must be 64 hex characters or 32 UTF-8 bytes"
        'resolve-secret $ %{} 'CodeEntry $ :code
          quote $ defn resolve-secret (opt dev? dev-fallback env-name)
            fn-type $ Fn (Option String) Bool String String $ -> (Result String String)
            match (non-empty-opt opt)
              (:some val) (Result :ok val)
              (:none)
                if dev? (Result :ok dev-fallback)
                  Result :err $ str "|missing required secret environment variable " env-name "| (set APP_ENV=dev to allow local development defaults)"
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.config $ :require
          calcit.web.auth :refer $ hex->buffer
    'app.wasi.db $ %{} 'FileEntry
      :defs $ {}
        'db-count-done-tasks $ %{} 'CodeEntry $ :code
          quote $ defn db-count-done-tasks (backend req-id owner q-low)
            fn-type $ Fn UnidBackend String String String
              -> $ Result Number UnidError
              :features :io
            let
                q $ if (.empty? q-low)
                  with-param
                    query-request (str req-id |-count-done-tasks) "|from tasks\nfilter owner_username == $owner && group_name == \"done\"\naggregate { done_count = count }"
                    , |owner $ unid-text owner
                  with-params
                    query-request (str req-id |-count-done-tasks) "|from tasks\nfilter owner_username == $owner && group_name == \"done\" && contains_text (lower text) $q\naggregate { done_count = count }"
                    {}
                      |owner $ unid-text owner
                      |q $ unid-text q-low
              let?
                  resp $ execute-backend backend q
                match
                  .first $ :rows resp
                  (:none) (Result :ok 0)
                  (:some row)
                    match (row-safe-int row |done_count)
                      (:ok n) (Result :ok n)
                      (:err _)
                        match (decode-opt-int-col row |done_count)
                          (:err msg)
                            Result :err $ decode-err msg
                          (:ok cnt-opt)
                            match cnt-opt
                              (:none) (Result :ok 0)
                              (:some n) (Result :ok n)
        'db-create-task $ %{} 'CodeEntry $ :code
          quote $ defn db-create-task (backend req-id owner text group-name now-ms)
            fn-type $ Fn UnidBackend String String String String Number
              -> $ Result TaskRecord UnidError
              :features :io
            let?
                tid $ db-next-id-from-query backend (str req-id |-next-tid) "|from tasks\naggregate { max_id = max id }"
              let
                  task $ TaskRecord :id tid :owner-username owner :text text :group-name group-name :sort-order now-ms :created-at-ms now-ms :updated-at-ms now-ms
                  q $ with-param
                    query-request (str req-id |-ins-task) "|insert tasks $row\nreturning"
                    , |row $ encode-task-row task
                let?
                    resp $ execute-backend backend q
                  match
                    .first $ :rows resp
                    (:none)
                      Result :err $ decode-err "|insert tasks returned no rows"
                    (:some row)
                      match (decode-task-row row)
                        (:err msg)
                          Result :err $ decode-err msg
                        (:ok saved) (Result :ok saved)
        'db-delete-task $ %{} 'CodeEntry $ :code
          quote $ defn db-delete-task (backend req-id id owner)
            fn-type $ Fn UnidBackend String Number String
              -> $ Result Bool UnidError
              :features :io
            let
                q $ with-params
                  query-request (str req-id |-del-task) "|delete tasks\nfilter id == $id && owner_username == $owner\nreturning"
                  {}
                    |id $ unid-int id
                    |owner $ unid-text owner
              let?
                  resp $ execute-backend backend q
                Result :ok $ >
                  .len $ :rows resp
                  , 0
        'db-find-owner-task $ %{} 'CodeEntry $ :code
          quote $ defn db-find-owner-task (backend req-id id owner)
            fn-type $ Fn UnidBackend String Number String
              -> $ Result (Option TaskRecord) UnidError
              :features :io
            let
                q $ with-params
                  query-request (str req-id |-find-task) "|from tasks\nfilter id == $id && owner_username == $owner\ntake 1"
                  {}
                    |id $ unid-int id
                    |owner $ unid-text owner
              let?
                  resp $ execute-backend backend q
                match
                  .first $ :rows resp
                  (:none) (Result :ok None)
                  (:some row)
                    match (decode-task-row row)
                      (:err msg)
                        Result :err $ decode-err msg
                      (:ok task)
                        Result :ok $ Some task
        'db-find-user-by-username $ %{} 'CodeEntry $ :code
          quote $ defn db-find-user-by-username (backend req-id username)
            fn-type $ Fn UnidBackend String String
              -> $ Result (Option UserRecord) UnidError
              :features :io
            let
                q $ with-param
                  query-request (str req-id |-find-user) "|from users\nfilter username == $username\ntake 1"
                  , |username $ unid-text username
              let?
                  resp $ execute-backend backend q
                match
                  .first $ :rows resp
                  (:none) (Result :ok None)
                  (:some row)
                    match (decode-user-row row)
                      (:err msg)
                        Result :err $ decode-err msg
                      (:ok u)
                        Result :ok $ Some u
        'db-health $ %{} 'CodeEntry $ :code
          quote $ defn db-health (backend)
            fn-type $ Fn UnidBackend
              -> $ Result HealthStatus UnidError
              :features :io
            health-backend backend
        'db-insert-user $ %{} 'CodeEntry $ :code
          quote $ defn db-insert-user (backend req-id username nickname password-hash now-ms)
            fn-type $ Fn UnidBackend String String String String Number
              -> $ Result UserRecord UnidError
              :features :io
            let?
                uid $ db-next-id-from-query backend (str req-id |-next-uid) "|from users\naggregate { max_id = max id }"
              let
                  user $ UserRecord :id uid :username username :nickname nickname :password-hash password-hash :created-at-ms now-ms
                  q $ with-param
                    query-request (str req-id |-ins-user) "|insert users $user\nreturning"
                    , |user $ encode-user-row user
                let?
                    resp $ execute-backend backend q
                  match
                    .first $ :rows resp
                    (:none)
                      Result :err $ decode-err "|insert users returned no rows"
                    (:some row)
                      match (decode-user-row row)
                        (:err msg)
                          Result :err $ decode-err msg
                        (:ok saved-user) (Result :ok saved-user)
        'db-list-done-tasks $ %{} 'CodeEntry $ :code
          quote $ defn db-list-done-tasks (backend req-id owner q-low page limit)
            fn-type $ Fn UnidBackend String String String Number Number
              -> $ Result (List TaskRecord) UnidError
              :features :io
            let
                start-row $ + (* page limit) 1
                end-row $ + start-row $ - limit 1
                take-line $ str "|take " start-row |..= end-row
                q $ if (.empty? q-low)
                  with-param
                    query-request (str req-id |-list-done-tasks)
                      str "|from tasks\nfilter owner_username == $owner && group_name == \"done\"\nsort -updated_at_ms\n" take-line
                    , |owner $ unid-text owner
                  with-params
                    query-request (str req-id |-list-done-tasks)
                      str "|from tasks\nfilter owner_username == $owner && group_name == \"done\" && contains_text (lower text) $q\nsort -updated_at_ms\n" take-line
                    {}
                      |owner $ unid-text owner
                      |q $ unid-text q-low
              let?
                  resp $ execute-backend backend q
                decode-task-rows-loop (:rows resp) 0
                  .len $ :rows resp
                  []
        'db-list-tasks $ %{} 'CodeEntry $ :code
          quote $ defn db-list-tasks (backend req-id owner)
            fn-type $ Fn UnidBackend String String
              -> $ Result (List TaskRecord) UnidError
              :features :io
            let
                q $ with-param
                  query-request (str req-id |-list-tasks) "|from tasks\nfilter owner_username == $owner && group_name != \"done\"\nsort sort_order"
                  , |owner $ unid-text owner
              let?
                  resp $ execute-backend backend q
                decode-task-rows-loop (:rows resp) 0
                  .len $ :rows resp
                  []
        'db-next-id-from-query $ %{} 'CodeEntry $ :code
          quote $ defn db-next-id-from-query (backend req-id query-src)
            fn-type $ Fn UnidBackend String String
              -> $ Result Number UnidError
              :features :io
            let
                q $ query-request req-id query-src
              let?
                  resp $ execute-backend backend q
                match
                  .first $ :rows resp
                  (:none) (Result :ok 1)
                  (:some row)
                    match (decode-opt-int-col row |max_id)
                      (:err msg)
                        Result :err $ decode-err msg
                      (:ok max-opt)
                        match max-opt
                          (:none) (Result :ok 1)
                          (:some max-val)
                            Result :ok $ + max-val 1
        'db-update-task $ %{} 'CodeEntry $ :code
          quote $ defn db-update-task (backend req-id id owner text group-name sort-order updated-at-ms)
            fn-type $ Fn UnidBackend String Number String String String Number Number
              -> $ Result (Option TaskRecord) UnidError
              :features :io
            let
                q $ with-params
                  query-request (str req-id |-upd-task) "|update tasks\nfilter id == $id && owner_username == $owner\nset text = $text\nset group_name = $group_name\nset sort_order = $sort_order\nset updated_at_ms = $updated_at_ms\nreturning"
                  {}
                    |id $ unid-int id
                    |owner $ unid-text owner
                    |text $ unid-text text
                    |group_name $ unid-text group-name
                    |sort_order $ unid-int sort-order
                    |updated_at_ms $ unid-int updated-at-ms
              let?
                  resp $ execute-backend backend q
                match
                  .first $ :rows resp
                  (:none) (Result :ok None)
                  (:some row)
                    match (decode-task-row row)
                      (:err msg)
                        Result :err $ decode-err msg
                      (:ok task)
                        Result :ok $ Some task
        'decode-err $ %{} 'CodeEntry $ :code
          quote $ defn decode-err (msg)
            fn-type $ Fn String $ -> UnidError
            unid-error |E_DECODE msg
        'decode-task-rows-loop $ %{} 'CodeEntry $ :code
          quote $ defn decode-task-rows-loop (rows i n acc)
            fn-type $ Fn
              List $ Map String UnidValue
              , Number Number (List TaskRecord)
                -> $ Result (List TaskRecord) UnidError
            if (>= i n) (Result :ok acc)
              match (.get rows i)
                (:none) (Result :ok acc)
                (:some row)
                  match (decode-task-row row)
                    (:err msg)
                      Result :err $ decode-err msg
                    (:ok task)
                      recur rows (+ i 1) n $ .append acc task
        'unid-error->api-error $ %{} 'CodeEntry $ :code
          quote $ defn unid-error->api-error (err req-id)
            fn-type $ Fn UnidError String $ -> ApiError
            let
                code $ :code err
                msg $ :message err
                base $ cond
                    or (= code |E_UNIQUE) (= code |E_CONFLICT)
                    conflict-error msg
                  (or (= code |E_VALIDATION) (= code |E_SYNTAX))
                    bad-request msg
                  true $ bad-gateway $ str "|database error (" code "|): " msg
              with-error-request-id base req-id
        'woodenlist-wasi-backend $ %{} 'CodeEntry $ :code
          quote $ defn woodenlist-wasi-backend (cfg)
            fn-type $ Fn AppConfig $ -> UnidBackend
            wasi-backend $ with-bearer-token (default-client-config) (:unionid-token cfg)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.db $ :require
          app.wasi.config :refer $ AppConfig
          app.wasi.domain :refer $ TaskRecord UserRecord conflict-error decode-opt-int-col decode-task-row decode-user-row encode-task-row encode-user-row
          calcit.web.http :refer $ ApiError bad-gateway bad-request with-error-request-id
          unionid.client :refer $ UnidBackend execute-backend health-backend wasi-backend
          unionid.protocol :refer $ HealthStatus UnidError query-request unid-error with-param with-params
          unionid.wasi :refer $ default-client-config with-bearer-token
          unionid.wire :refer $ UnidValue row-safe-int unid-int unid-text
    'app.wasi.domain $ %{} 'FileEntry
      :defs $ {}
        'AuthUser $ %{} 'CodeEntry
          :code $ quote $ defstruct AuthUser (:id Number) (:username String) (:nickname String)
          :schema $ quote StructDef
        'HealthInfo $ %{} 'CodeEntry
          :code $ quote $ defstruct HealthInfo (:ok Bool) (:service String) (:db-ok Bool) (:read-only Bool)
          :schema $ quote StructDef
        'TaskRecord $ %{} 'CodeEntry
          :code $ quote $ defstruct TaskRecord (:id Number) (:owner-username String) (:text String) (:group-name String) (:sort-order Number) (:created-at-ms Number) (:updated-at-ms Number)
          :schema $ quote StructDef
        'UserRecord $ %{} 'CodeEntry
          :code $ quote $ defstruct UserRecord (:id Number) (:username String) (:nickname String) (:password-hash String) (:created-at-ms Number)
          :schema $ quote StructDef
        'conflict-error $ %{} 'CodeEntry $ :code
          quote $ defn conflict-error (msg)
            fn-type $ Fn String $ -> ApiError
            ApiError :status (assert-type 409 UInt16) :code |conflict :message msg :request-id None
        'decode-opt-int-col $ %{} 'CodeEntry $ :code
          quote $ defn decode-opt-int-col (row col)
            fn-type $ Fn (Map String UnidValue) String $ ->
              Result (Option Number) String
            let?
                opt-val $ row-option row col
              match opt-val
                (:none) (Result :ok None)
                (:some inner)
                  let?
                      n $ row-safe-int
                        {} $ |v inner
                        , |v
                    Result :ok $ Some n
        'decode-task-row $ %{} 'CodeEntry $ :code
          quote $ defn decode-task-row (row)
            fn-type $ Fn (Map String UnidValue)
              -> $ Result TaskRecord String
            let?
                id $ row-safe-int row |id
                owner $ row-text row |owner_username
                text $ row-text row |text
                group-name $ row-text row |group_name
                sort-order $ row-safe-int row |sort_order
                created-at-ms $ row-safe-int row |created_at_ms
                updated-at-ms $ row-safe-int row |updated_at_ms
              Result :ok $ TaskRecord :id id :owner-username owner :text text :group-name group-name :sort-order sort-order :created-at-ms created-at-ms :updated-at-ms updated-at-ms
        'decode-user-row $ %{} 'CodeEntry $ :code
          quote $ defn decode-user-row (row)
            fn-type $ Fn (Map String UnidValue)
              -> $ Result UserRecord String
            let?
                id $ row-safe-int row |id
                username $ row-text row |username
                nickname $ row-text row |nickname
                phc $ row-text row |password_hash
                created-at-ms $ row-safe-int row |created_at_ms
              Result :ok $ UserRecord :id id :username username :nickname nickname :password-hash phc :created-at-ms created-at-ms
        'encode-task-row $ %{} 'CodeEntry $ :code
          quote $ defn encode-task-row (t)
            fn-type $ Fn TaskRecord $ -> UnidValue
            unid-record $ {}
              |id $ unid-int $ :id t
              |owner_username $ unid-text $ :owner-username t
              |text $ unid-text $ :text t
              |group_name $ unid-text $ :group-name t
              |sort_order $ unid-int $ :sort-order t
              |created_at_ms $ unid-int $ :created-at-ms t
              |updated_at_ms $ unid-int $ :updated-at-ms t
        'encode-user-row $ %{} 'CodeEntry $ :code
          quote $ defn encode-user-row (u)
            fn-type $ Fn UserRecord $ -> UnidValue
            unid-record $ {}
              |id $ unid-int $ :id u
              |username $ unid-text $ :username u
              |nickname $ unid-text $ :nickname u
              |password_hash $ unid-text $ :password-hash u
              |created_at_ms $ unid-int $ :created-at-ms u
        'expect-json-object $ %{} 'CodeEntry $ :code
          quote $ defn expect-json-object (doc)
            fn-type $ Fn JsonValue $ ->
              Result (Map String JsonValue) String
            match doc
              (:object obj) (Result :ok obj)
              _ $ Result :err "|expected JSON object"
        'has-whitespace-loop $ %{} 'CodeEntry $ :code
          quote $ defn has-whitespace-loop (s i n)
            fn-type $ Fn String Number Number $ -> Bool
            if (>= i n) false $ let
                ch $ .slice s i $ Some (+ i 1)
              if
                or (= ch "| ")
                  or (= ch "|\t")
                    or (= ch "|\n") (= ch "|")
                , true $ recur s (+ i 1) n
        'json->auth-user $ %{} 'CodeEntry $ :code
          quote $ defn json->auth-user (doc)
            fn-type $ Fn JsonValue $ -> (Result AuthUser String)
            let?
                obj $ expect-json-object doc
                id $ json-req-int obj |id
                username $ json-req-string obj |username
                nickname $ json-req-string obj |nickname
              Result :ok $ AuthUser :id id :username username :nickname nickname
        'json->health-info $ %{} 'CodeEntry $ :code
          quote $ defn json->health-info (doc)
            fn-type $ Fn JsonValue $ -> (Result HealthInfo String)
            let?
                obj $ expect-json-object doc
                ok? $ json-req-bool obj |ok
                svc $ json-req-string obj |service
                db-obj $ json-req-object obj |db
                db-ok $ json-req-bool db-obj |ok
                ro $ json-req-bool db-obj |read_only
              Result :ok $ HealthInfo :ok ok? :service svc :db-ok db-ok :read-only ro
        'json->task $ %{} 'CodeEntry $ :code
          quote $ defn json->task (doc)
            fn-type $ Fn JsonValue $ -> (Result TaskRecord String)
            let?
                obj $ expect-json-object doc
                id $ json-req-int obj |id
                owner $ json-req-string obj |owner_username
                text $ json-req-string obj |text
                group-name $ json-req-string obj |group_name
                sort-order $ json-req-int obj |sort_order
                created-at-ms $ json-req-int obj |created_at_ms
                updated-at-ms $ json-req-int obj |updated_at_ms
              Result :ok $ TaskRecord :id id :owner-username owner :text text :group-name group-name :sort-order sort-order :created-at-ms created-at-ms :updated-at-ms updated-at-ms
        'json->tasks-loop $ %{} 'CodeEntry $ :code
          quote $ defn json->tasks-loop (xs i n acc)
            fn-type $ Fn (List JsonValue) Number Number (List TaskRecord)
              -> $ Result (List TaskRecord) String
            if (>= i n) (Result :ok acc)
              match (.get xs i)
                (:none) (Result :ok acc)
                (:some item)
                  let?
                      t $ json->task item
                    recur xs (+ i 1) n $ .append acc t
        'json-req-array $ %{} 'CodeEntry $ :code
          quote $ defn json-req-array (obj k)
            fn-type $ Fn (Map String JsonValue) String $ ->
              Result (List JsonValue) String
            match (.get obj k)
              (:none)
                Result :err $ str "|missing field: " k
              (:some v)
                match v
                  (:array xs) (Result :ok xs)
                  _ $ Result :err $ str "|expected array field: " k
        'json-req-bool $ %{} 'CodeEntry $ :code
          quote $ defn json-req-bool (obj k)
            fn-type $ Fn (Map String JsonValue) String $ -> (Result Bool String)
            match (.get obj k)
              (:none)
                Result :err $ str "|missing field: " k
              (:some v)
                match v
                  (:bool b) (Result :ok b)
                  _ $ Result :err $ str "|expected bool field: " k
        'json-req-int $ %{} 'CodeEntry $ :code
          quote $ defn json-req-int (obj k)
            fn-type $ Fn (Map String JsonValue) String $ -> (Result Number String)
            match (.get obj k)
              (:none)
                Result :err $ str "|missing field: " k
              (:some v)
                match v
                  (:number n)
                    if
                      = (floor n) n
                      Result :ok n
                      Result :err $ str "|expected integer field: " k
                  _ $ Result :err $ str "|expected integer field: " k
        'json-req-object $ %{} 'CodeEntry $ :code
          quote $ defn json-req-object (obj k)
            fn-type $ Fn (Map String JsonValue) String $ ->
              Result (Map String JsonValue) String
            match (.get obj k)
              (:none)
                Result :err $ str "|missing field: " k
              (:some v)
                match v
                  (:object m) (Result :ok m)
                  _ $ Result :err $ str "|expected object field: " k
        'json-req-string $ %{} 'CodeEntry $ :code
          quote $ defn json-req-string (obj k)
            fn-type $ Fn (Map String JsonValue) String $ -> (Result String String)
            match (.get obj k)
              (:none)
                Result :err $ str "|missing field: " k
              (:some v)
                match v
                  (:string s) (Result :ok s)
                  _ $ Result :err $ str "|expected string field: " k
        'normalize-username $ %{} 'CodeEntry $ :code
          quote $ defn normalize-username (raw)
            fn-type $ Fn String $ -> (Result String String)
            let
                trimmed $ .trim raw "| "
                n $ .len trimmed
              cond
                  < n 2
                  Result :err "|username must be at least 2 characters"
                (> n 32) (Result :err "|username must be at most 32 characters")
                (has-whitespace-loop trimmed 0 n) (Result :err "|username cannot contain whitespace")
                true $ Result :ok trimmed
        'task->json $ %{} 'CodeEntry $ :code
          quote $ defn task->json (t)
            fn-type $ Fn TaskRecord $ -> JsonValue
            JsonValue :object $ {}
              |id $ JsonValue :number $ :id t
              |owner_username $ JsonValue :string $ :owner-username t
              |text $ JsonValue :string $ :text t
              |group_name $ JsonValue :string $ :group-name t
              |sort_order $ JsonValue :number $ :sort-order t
              |created_at_ms $ JsonValue :number $ :created-at-ms t
              |updated_at_ms $ JsonValue :number $ :updated-at-ms t
        'user->public-json $ %{} 'CodeEntry $ :code
          quote $ defn user->public-json (u)
            fn-type $ Fn UserRecord $ -> JsonValue
            JsonValue :object $ {}
              |id $ JsonValue :number $ :id u
              |username $ JsonValue :string $ :username u
              |nickname $ JsonValue :string $ :nickname u
        'validate-group-name $ %{} 'CodeEntry $ :code
          quote $ defn validate-group-name (raw)
            fn-type $ Fn String $ -> (Result String String)
            let
                trimmed $ .trim raw "| "
              cond
                  or (= trimmed |working)
                    or (= trimmed |pending) (= trimmed |done)
                  Result :ok trimmed
                true $ Result :err "|group_name must be one of working, pending, done"
        'validate-password $ %{} 'CodeEntry $ :code
          quote $ defn validate-password (raw)
            fn-type $ Fn String $ -> (Result String String)
            if
              < (.len raw) 8
              Result :err "|password must be at least 8 characters"
              Result :ok raw
        'validate-task-text $ %{} 'CodeEntry $ :code
          quote $ defn validate-task-text (raw)
            fn-type $ Fn String $ -> (Result String String)
            let
                trimmed $ .trim raw "| "
                n $ .len trimmed
              cond
                  = n 0
                  Result :err "|task text cannot be empty"
                (> n 2000) (Result :err "|task text must be at most 2000 characters")
                true $ Result :ok trimmed
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.domain $ :require
          calcit.web.http :refer $ ApiError
          unionid.wire :refer $ UnidValue row-option row-safe-int row-text unid-int unid-record unid-text
    'app.wasi.http $ %{} 'FileEntry
      :defs $ {}
        'app-middlewares $ %{} 'CodeEntry $ :code
          quote $ defn app-middlewares ()
            fn-type $ Fn
              -> $ List $ Fn WebContext
                Fn WebContext (-> HttpResponse) (:features :io)
                -> HttpResponse
                :features :io
              :features :io
            let
                cors-cfg $ CorsConfig :allowed-origins ([] |http://127.0.0.1:8080 |http://localhost:8080 |http://127.0.0.1:3000 |http://localhost:3000) :allowed-methods ([] |GET |POST |PUT |DELETE |OPTIONS) :allowed-headers ([] |Authorization |Content-Type |X-Request-Id) :exposed-headers ([] |X-Request-Id |ETag) :allow-credentials true :max-age-seconds 600
              [] (cors-middleware cors-cfg) security-headers-middleware
        'app-routes $ %{} 'CodeEntry
          :code $ quote $ defn app-routes (cfg backend)
            fn-type $ Fn AppConfig UnidBackend $ -> (List Route)
            let
                auth-mw $ bearer-or-cookie-auth-middleware (:jwt-secret cfg) (:session-key cfg) (:cookie-name cfg)
                public-routes $ []
                  Route :method (HttpMethod :get) :pattern |/health :handler $ make-health-handler backend
                  calcit.web.router/client-error-route
                  Route :method (HttpMethod :post) :pattern |/api/auth/register :handler $ make-register-handler cfg backend
                  Route :method (HttpMethod :post) :pattern |/api/auth/login :handler $ make-login-handler cfg backend
                  Route :method (HttpMethod :post) :pattern |/api/auth/logout :handler $ make-logout-handler cfg
                  Route :method (HttpMethod :post) :pattern |/api/auth/qr-exchange :handler $ make-qr-exchange-handler cfg backend
                authed-routes $ wrap-routes ([] auth-mw)
                  []
                    Route :method (HttpMethod :get) :pattern |/api/auth/me :handler $ make-me-handler backend
                    Route :method (HttpMethod :post) :pattern |/api/auth/qr-token :handler $ make-qr-token-handler cfg
                    Route :method (HttpMethod :get) :pattern |/api/tasks :handler $ make-list-tasks-handler backend
                    Route :method (HttpMethod :get) :pattern |/api/tasks/done :handler $ make-list-done-tasks-handler backend
                    Route :method (HttpMethod :post) :pattern |/api/tasks :handler $ make-create-task-handler backend
                    Route :method (HttpMethod :put) :pattern |/api/tasks/:id :handler $ make-update-task-handler backend
                    Route :method (HttpMethod :delete) :pattern |/api/tasks/:id :handler $ make-delete-task-handler backend
              .concat public-routes authed-routes
          :tests $ []
            %{} 'TestEntry (:name |argon2id-and-invite-code-gate)
              :code $ quote $ do
                match (calcit.web.auth/hash-password |super-secret-pass-2026)
                  (:err msg) (raise msg)
                  (:ok phc)
                    do
                      assert= (Result :ok true) (calcit.web.auth/verify-password |super-secret-pass-2026 phc)
                      assert= (Result :ok false) (calcit.web.auth/verify-password |wrong-password phc)
                let
                    cfg-no-invite $ .unwrap $ app.wasi.config/build-app-config (Some |dev) None None None None
                    cfg-with-invite $ .unwrap $ app.wasi.config/build-app-config (Some |dev) None None None (Some |INVITE-2026)
                    alice-row $ {}
                      |id $ unionid.wire/unid-int 1
                      |username $ unionid.wire/unid-text |alice
                      |nickname $ unionid.wire/unid-text |Alice
                      |password_hash $ unionid.wire/unid-text |phc
                      |created_at_ms $ unionid.wire/unid-int 1700000000000
                    store $ -> (unionid.mock/empty-mock-store)
                      unionid.mock/with-mock-rows "|from users\naggregate { max_id = max id }" ([]) ([])
                      unionid.mock/with-mock-rows "|insert users $user\nreturning" ([]) ([] alice-row)
                    backend $ unionid.client/mock-backend store
                    reg-body $ .to-json $ JsonValue :object
                      {}
                        |username $ JsonValue :string |alice
                        |password $ JsonValue :string |password1234
                        |invite_code $ JsonValue :string |INVITE-2026
                        |nickname $ JsonValue :string |Alice
                    bad-invite-body $ .to-json $ JsonValue :object
                      {}
                        |username $ JsonValue :string |alice
                        |password $ JsonValue :string |password1234
                        |invite_code $ JsonValue :string |WRONG-CODE
                    mk-req $ fn (body-str)
                      fn-type $ Fn String $ -> HttpRequest
                      HttpRequest :method (HttpMethod :post) :path |/api/auth/register :headers
                        [] $ calcit.web.http/make-header |content-type |application/json
                        , :body $ HttpBody :text body-str
                    resp-closed $ .unwrap $ app.wasi.http/handle-request-with-backend cfg-no-invite backend (mk-req reg-body)
                    resp-wrong $ .unwrap $ app.wasi.http/handle-request-with-backend cfg-with-invite backend (mk-req bad-invite-body)
                    resp-ok $ .unwrap $ app.wasi.http/handle-request-with-backend cfg-with-invite backend (mk-req reg-body)
                  assert= (assert-type 403 UInt16) (:status resp-closed)
                  assert= (assert-type 403 UInt16) (:status resp-wrong)
                  assert= (assert-type 201 UInt16) (:status resp-ok)
              :tags $ #{} :io
            %{} 'TestEntry (:name |qr-login-token-issue-and-exchange)
              :code $ quote $ let
                  cfg $ .unwrap $ app.wasi.config/build-app-config (Some |dev) None None None None
                  now-ms $ floor $ unix-time-ms
                  p-alice $ calcit.web.auth/AuthPrincipal :subject |alice :roles ([] |user) :issued-at-ms now-ms :expires-at-ms (+ now-ms 3600000) :session-id |sess-qr
                  tok-a $ .unwrap $ calcit.web.auth/sign-jwt-hs256 (:jwt-secret cfg) p-alice
                  alice-row $ {}
                    |id $ unionid.wire/unid-int 1
                    |username $ unionid.wire/unid-text |alice
                    |nickname $ unionid.wire/unid-text |Alice
                    |password_hash $ unionid.wire/unid-text |phc
                    |created_at_ms $ unionid.wire/unid-int 1700000000000
                  store $ -> (unionid.mock/empty-mock-store)
                    unionid.mock/with-mock-rows "|from users\nfilter username == $username\ntake 1" ([]) ([] alice-row)
                  backend $ unionid.client/mock-backend store
                  unauth-issue-resp $ .unwrap $ app.wasi.http/handle-request-with-backend cfg backend
                    HttpRequest :method (HttpMethod :post) :path |/api/auth/qr-token :headers ([]) :body $ HttpBody :empty
                  issue-resp $ .unwrap $ app.wasi.http/handle-request-with-backend cfg backend
                    HttpRequest :method (HttpMethod :post) :path |/api/auth/qr-token :headers
                      [] $ calcit.web.http/make-header |authorization $ str "|Bearer " tok-a
                      , :body $ HttpBody :empty
                assert= (assert-type 401 UInt16) (:status unauth-issue-resp)
                assert= (assert-type 200 UInt16) (:status issue-resp)
                let
                    issue-body $ match (:body issue-resp)
                      (:text s) s
                      _ $ raise "|expected text body for qr-token"
                    issue-doc $ .unwrap $ json:parse issue-body
                    qr-token $ match issue-doc
                      (:object m)
                        match (.get m |token)
                          (:some t-val)
                            match t-val
                              (:string s) s
                              _ $ raise "|expected string token"
                          (:none) (raise "|missing token field")
                      _ $ raise "|expected json object"
                    mk-exchange-req $ fn (tok)
                      fn-type $ Fn String $ -> HttpRequest
                      HttpRequest :method (HttpMethod :post) :path |/api/auth/qr-exchange :headers
                        [] $ calcit.web.http/make-header |content-type |application/json
                        , :body $ HttpBody :text $ .to-json
                          JsonValue :object $ {} $ |token (JsonValue :string tok)
                    exchange-ok $ .unwrap $ app.wasi.http/handle-request-with-backend cfg backend (mk-exchange-req qr-token)
                    exchange-bad $ .unwrap $ app.wasi.http/handle-request-with-backend cfg backend (mk-exchange-req |invalid.token)
                  assert= (assert-type 200 UInt16) (:status exchange-ok)
                  assert= (assert-type 401 UInt16) (:status exchange-bad)
                  match (:body exchange-ok)
                    (:text s)
                      do
                        assert= true $ .includes? s "|\"username\":\"alice\""
                        assert= true $ .includes? s "|\"token\":"
                    _ $ raise "|expected text body for qr-exchange"
              :tags $ #{} :io
            %{} 'TestEntry (:name |strict-two-user-task-isolation)
              :code $ quote $ let
                  cfg $ .unwrap $ app.wasi.config/build-app-config (Some |dev) None None None (Some |WOOD-KEY)
                  now-ms $ floor $ unix-time-ms
                  p-alice $ calcit.web.auth/AuthPrincipal :subject |alice :roles ([] |user) :issued-at-ms now-ms :expires-at-ms (+ now-ms 3600000) :session-id |sess-a
                  p-bob $ calcit.web.auth/AuthPrincipal :subject |bob :roles ([] |user) :issued-at-ms now-ms :expires-at-ms (+ now-ms 3600000) :session-id |sess-b
                  tok-a $ .unwrap $ calcit.web.auth/sign-jwt-hs256 (:jwt-secret cfg) p-alice
                  tok-b $ .unwrap $ calcit.web.auth/sign-jwt-hs256 (:jwt-secret cfg) p-bob
                  alice-task-row $ {}
                    |id $ unionid.wire/unid-int 10
                    |owner_username $ unionid.wire/unid-text |alice
                    |text $ unionid.wire/unid-text "|Alice Private Task"
                    |group_name $ unionid.wire/unid-text |working
                    |sort_order $ unionid.wire/unid-int now-ms
                    |created_at_ms $ unionid.wire/unid-int now-ms
                    |updated_at_ms $ unionid.wire/unid-int now-ms
                  alice-pending-row $ {}
                    |id $ unionid.wire/unid-int 11
                    |owner_username $ unionid.wire/unid-text |alice
                    |text $ unionid.wire/unid-text "|Alice Pending Task"
                    |group_name $ unionid.wire/unid-text |pending
                    |sort_order $ unionid.wire/unid-int $ + now-ms 1
                    |created_at_ms $ unionid.wire/unid-int now-ms
                    |updated_at_ms $ unionid.wire/unid-int now-ms
                  alice-done-cnt-row $ {} $ |done_count (unionid.wire/unid-int 42)
                  alice-store $ -> (unionid.mock/empty-mock-store)
                    unionid.mock/with-mock-rows "|from tasks\nfilter owner_username == $owner && group_name != \"done\"\nsort sort_order" ([]) ([] alice-task-row alice-pending-row)
                    unionid.mock/with-mock-rows "|from tasks\nfilter owner_username == $owner && group_name == \"done\"\naggregate { done_count = count }" ([]) ([] alice-done-cnt-row)
                  bob-empty-store $ -> (unionid.mock/empty-mock-store)
                    unionid.mock/with-mock-rows "|from tasks\nfilter owner_username == $owner && group_name != \"done\"\nsort sort_order" ([]) ([])
                    unionid.mock/with-mock-rows "|from tasks\nfilter owner_username == $owner && group_name == \"done\"\naggregate { done_count = count }" ([]) ([])
                    unionid.mock/with-mock-rows "|from tasks\nfilter id == $id && owner_username == $owner\ntake 1" ([]) ([])
                    unionid.mock/with-mock-rows "|delete tasks\nfilter id == $id && owner_username == $owner\nreturning" ([]) ([])
                  alice-backend $ unionid.client/mock-backend alice-store
                  bob-backend $ unionid.client/mock-backend bob-empty-store
                  mk-auth-req $ fn (method path tok body)
                    fn-type $ Fn HttpMethod String String HttpBody $ -> HttpRequest
                    HttpRequest :method method :path path :headers
                      []
                        calcit.web.http/make-header |authorization $ str "|Bearer " tok
                        calcit.web.http/make-header |content-type |application/json
                      , :body body
                  resp-a-list $ .unwrap $ app.wasi.http/handle-request-with-backend cfg alice-backend
                    mk-auth-req (HttpMethod :get) |/api/tasks tok-a $ HttpBody :empty
                  resp-b-list $ .unwrap $ app.wasi.http/handle-request-with-backend cfg bob-backend
                    mk-auth-req (HttpMethod :get) |/api/tasks tok-b $ HttpBody :empty
                  upd-body $ .to-json $ JsonValue :object
                    {} $ |group_name $ JsonValue :string |done
                  resp-b-upd $ .unwrap $ app.wasi.http/handle-request-with-backend cfg bob-backend
                    mk-auth-req (HttpMethod :put) |/api/tasks/10 tok-b $ HttpBody :text upd-body
                  resp-b-del $ .unwrap $ app.wasi.http/handle-request-with-backend cfg bob-backend
                    mk-auth-req (HttpMethod :delete) |/api/tasks/10 tok-b $ HttpBody :empty
                  resp-unauth $ .unwrap $ app.wasi.http/handle-request-with-backend cfg alice-backend
                    HttpRequest :method (HttpMethod :get) :path |/api/tasks :headers ([]) :body $ HttpBody :empty
                assert= (assert-type 200 UInt16) (:status resp-a-list)
                assert= (assert-type 200 UInt16) (:status resp-b-list)
                assert= (assert-type 404 UInt16) (:status resp-b-upd)
                assert= (assert-type 404 UInt16) (:status resp-b-del)
                assert= (assert-type 401 UInt16) (:status resp-unauth)
                match (:body resp-a-list)
                  (:text s)
                    do
                      assert= true $ .includes? s "|Alice Private Task"
                      assert= true $ .includes? s "|Alice Pending Task"
                      assert= true $ .includes? s "|\"done_count\":42"
                  _ $ raise "|expected text body for alice list"
                match (:body resp-b-list)
                  (:text s)
                    do
                      assert= false $ .includes? s "|Alice Private Task"
                      assert= true $ .includes? s "|\"done_count\":0"
                  _ $ raise "|expected text body for bob list"
              :tags $ #{} :io
            %{} 'TestEntry (:name |done-tasks-pagination-and-isolation)
              :code $ quote $ let
                  cfg $ .unwrap $ app.wasi.config/build-app-config (Some |dev) None None None None
                  now-ms $ floor $ unix-time-ms
                  p-alice $ calcit.web.auth/AuthPrincipal :subject |alice :roles ([] |user) :issued-at-ms now-ms :expires-at-ms (+ now-ms 3600000) :session-id |sess-done-a
                  p-bob $ calcit.web.auth/AuthPrincipal :subject |bob :roles ([] |user) :issued-at-ms now-ms :expires-at-ms (+ now-ms 3600000) :session-id |sess-done-b
                  tok-a $ .unwrap $ calcit.web.auth/sign-jwt-hs256 (:jwt-secret cfg) p-alice
                  tok-b $ .unwrap $ calcit.web.auth/sign-jwt-hs256 (:jwt-secret cfg) p-bob
                  mk-done-row $ fn (id txt ts)
                    fn-type $ Fn Number String Number $ -> (Map String unionid.wire/UnidValue)
                    {}
                      |id $ unionid.wire/unid-int id
                      |owner_username $ unionid.wire/unid-text |alice
                      |text $ unionid.wire/unid-text txt
                      |group_name $ unionid.wire/unid-text |done
                      |sort_order $ unionid.wire/unid-int ts
                      |created_at_ms $ unionid.wire/unid-int ts
                      |updated_at_ms $ unionid.wire/unid-int ts
                  d1 $ mk-done-row 101 "|Ship Alpha release" $ + now-ms 300
                  d2 $ mk-done-row 102 "|Write Beta docs" $ + now-ms 200
                  d3 $ mk-done-row 103 "|Fix alpha bug" $ + now-ms 100
                  cnt-3-row $ {} $ |done_count (unionid.wire/unid-int 3)
                  cnt-2-row $ {} $ |done_count (unionid.wire/unid-int 2)
                  alice-store $ -> (unionid.mock/empty-mock-store)
                    unionid.mock/with-mock-rows "|from tasks\nfilter owner_username == $owner && group_name == \"done\"\naggregate { done_count = count }" ([]) ([] cnt-3-row)
                    unionid.mock/with-mock-rows "|from tasks\nfilter owner_username == $owner && group_name == \"done\"\nsort -updated_at_ms\ntake 1..=2" ([]) ([] d1 d2)
                    unionid.mock/with-mock-rows "|from tasks\nfilter owner_username == $owner && group_name == \"done\"\nsort -updated_at_ms\ntake 3..=4" ([]) ([] d3)
                    unionid.mock/with-mock-rows "|from tasks\nfilter owner_username == $owner && group_name == \"done\" && contains_text (lower text) $q\naggregate { done_count = count }" ([]) ([] cnt-2-row)
                    unionid.mock/with-mock-rows "|from tasks\nfilter owner_username == $owner && group_name == \"done\" && contains_text (lower text) $q\nsort -updated_at_ms\ntake 1..=2" ([]) ([] d1 d3)
                  bob-store $ -> (unionid.mock/empty-mock-store)
                    unionid.mock/with-mock-rows "|from tasks\nfilter owner_username == $owner && group_name == \"done\"\naggregate { done_count = count }" ([]) ([])
                  alice-backend $ unionid.client/mock-backend alice-store
                  bob-backend $ unionid.client/mock-backend bob-store
                  mk-get $ fn (path tok)
                    fn-type $ Fn String String $ -> HttpRequest
                    HttpRequest :method (HttpMethod :get) :path path :headers
                      [] $ calcit.web.http/make-header |authorization $ str "|Bearer " tok
                      , :body $ HttpBody :empty
                  resp-p0 $ .unwrap $ app.wasi.http/handle-request-with-backend cfg alice-backend (mk-get |/api/tasks/done?page=0&limit=2 tok-a)
                  resp-p1 $ .unwrap $ app.wasi.http/handle-request-with-backend cfg alice-backend (mk-get |/api/tasks/done?page=1&limit=2 tok-a)
                  resp-q $ .unwrap $ app.wasi.http/handle-request-with-backend cfg alice-backend (mk-get |/api/tasks/done?page=0&limit=2&q=ALPHA tok-a)
                  resp-bob $ .unwrap $ app.wasi.http/handle-request-with-backend cfg bob-backend (mk-get |/api/tasks/done?page=0&limit=2 tok-b)
                  resp-unauth $ .unwrap $ app.wasi.http/handle-request-with-backend cfg alice-backend
                    HttpRequest :method (HttpMethod :get) :path |/api/tasks/done :headers ([]) :body $ HttpBody :empty
                assert= (assert-type 200 UInt16) (:status resp-p0)
                assert= (assert-type 200 UInt16) (:status resp-p1)
                assert= (assert-type 200 UInt16) (:status resp-q)
                assert= (assert-type 200 UInt16) (:status resp-bob)
                assert= (assert-type 401 UInt16) (:status resp-unauth)
                match (:body resp-p0)
                  (:text s)
                    do
                      assert= true $ .includes? s "|Ship Alpha release"
                      assert= true $ .includes? s "|Write Beta docs"
                      assert= false $ .includes? s "|Fix alpha bug"
                      assert= true $ .includes? s "|\"total\":3"
                      assert= true $ .includes? s "|\"page\":0"
                      assert= true $ .includes? s "|\"limit\":2"
                  _ $ raise "|expected text body for page 0"
                match (:body resp-p1)
                  (:text s)
                    do
                      assert= false $ .includes? s "|Ship Alpha release"
                      assert= true $ .includes? s "|Fix alpha bug"
                      assert= true $ .includes? s "|\"total\":3"
                      assert= true $ .includes? s "|\"page\":1"
                  _ $ raise "|expected text body for page 1"
                match (:body resp-q)
                  (:text s)
                    do
                      assert= true $ .includes? s "|Ship Alpha release"
                      assert= true $ .includes? s "|Fix alpha bug"
                      assert= false $ .includes? s "|Write Beta docs"
                      assert= true $ .includes? s "|\"total\":2"
                  _ $ raise "|expected text body for search q"
                match (:body resp-bob)
                  (:text s)
                    do
                      assert= false $ .includes? s "|Ship Alpha release"
                      assert= true $ .includes? s "|\"total\":0"
                  _ $ raise "|expected text body for bob done list"
              :tags $ #{} :io
        'handle-request $ %{} 'CodeEntry $ :code
          quote $ defn handle-request (req)
            fn-type $ Fn HttpRequest
              -> $ Result HttpResponse String
              :features :env :io
            match (load-app-config)
              (:err msg)
                Result :ok $ error-response $ internal-error msg
              (:ok cfg)
                handle-request-with-backend cfg (woodenlist-wasi-backend cfg) req
        'handle-request-with-backend $ %{} 'CodeEntry $ :code
          quote $ defn handle-request-with-backend (cfg backend req)
            fn-type $ Fn AppConfig UnidBackend HttpRequest
              -> $ Result HttpResponse String
              :features :io
            serve-http (app-middlewares) (app-routes cfg backend) req
        'issue-auth-response $ %{} 'CodeEntry $ :code
          quote $ defn issue-auth-response (cfg ctx status user)
            fn-type $ Fn AppConfig WebContext UInt16 UserRecord
              -> $ Result HttpResponse ApiError
              :features :io
            let
                now-ms $ now-epoch-ms
                principal $ AuthPrincipal :subject (:username user) :roles ([] |user) :issued-at-ms now-ms :expires-at-ms (+ now-ms 2592000000) :session-id $ :request-id ctx
              let?
                  jwt $ map-err->api-error
                    sign-jwt-hs256 (:jwt-secret cfg) principal
                    fn (msg)
                      fn-type $ Fn String $ -> ApiError
                      internal-error $ str "|JWT signing error: " msg
                  sealed-sid $ map-err->api-error
                    seal-session (:session-key cfg) (:cookie-name cfg) principal
                    fn (msg)
                      fn-type $ Fn String $ -> ApiError
                      internal-error $ str "|session seal error: " msg
                let
                    cookie-hdr $ set-cookie-header (:cookie-name cfg) sealed-sid $ session-cookie-spec cfg
                    payload $ JsonValue :object $ {}
                      |ok $ JsonValue :bool true
                      |token $ JsonValue :string jwt
                      |user $ user->public-json user
                  Result :ok $ with-header (json-response status payload) (:name cookie-hdr) (:value cookie-hdr)
        'make-create-task-handler $ %{} 'CodeEntry $ :code
          quote $ defn make-create-task-handler (backend)
            fn-type $ Fn UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  doc $ read-json-body (:request ctx) 16384
                  obj $ require-json-object doc
                  raw-text $ json-req-str obj |text
                  text $ or-bad-request $ validate-task-text raw-text
                  raw-group $ json-opt-str obj |group_name |working
                  group-name $ or-bad-request $ validate-group-name raw-group
                  saved $ unid-res (:request-id ctx)
                    db-create-task backend (:request-id ctx) (:subject principal) text group-name $ now-epoch-ms
                Result :ok $ created-json $ JsonValue :object
                  {}
                    |ok $ JsonValue :bool true
                    |task $ task->json saved
        'make-delete-task-handler $ %{} 'CodeEntry $ :code
          quote $ defn make-delete-task-handler (backend)
            fn-type $ Fn UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  tid $ or-bad-request $ parse-route-id ctx
                  deleted? $ unid-res (:request-id ctx)
                    db-delete-task backend (:request-id ctx) tid $ :subject principal
                if deleted?
                  Result :ok $ ok-json $ JsonValue :object
                    {}
                      |ok $ JsonValue :bool true
                      |deleted_id $ JsonValue :number tid
                  Result :err $ not-found "|task not found"
        'make-health-handler $ %{} 'CodeEntry $ :code
          quote $ defn make-health-handler (backend)
            fn-type $ Fn UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            result-handler $ fn (ctx)
              fn-type $ Fn WebContext
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  st $ unid-res (:request-id ctx) (db-health backend)
                Result :ok $ ok-json $ JsonValue :object
                  {}
                    |ok $ JsonValue :bool $ :ok st
                    |service $ JsonValue :string |woodenlist
                    |db $ JsonValue :object $ {}
                      |ok $ JsonValue :bool $ :ok st
                      |read_only $ JsonValue :bool $ :read-only st
        'make-list-done-tasks-handler $ %{} 'CodeEntry $ :code
          quote $ defn make-list-done-tasks-handler (backend)
            fn-type $ Fn UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let
                  qmap $ :query ctx
                let?
                    page-opt $ or-bad-request $ query-int qmap |page
                    limit-opt $ or-bad-request $ query-int qmap |limit
                  let
                      raw-page $ match page-opt
                        (:none) 0
                        (:some p) p
                      page $ if (< raw-page 0) 0 raw-page
                      raw-limit $ match limit-opt
                        (:none) 40
                        (:some l) l
                      limit $ cond
                          < raw-limit 1
                          , 1
                        (> raw-limit 100) 100
                        true raw-limit
                      q-raw $ match (query-first qmap |q)
                        (:none) |
                        (:some s) (.trim s "| ")
                      q-low $ ascii-lower q-raw
                    let?
                        total $ unid-res (:request-id ctx)
                          db-count-done-tasks backend (:request-id ctx) (:subject principal) q-low
                        page-tasks $ if
                          >= (* page limit) total
                          Result :ok $ []
                          unid-res (:request-id ctx)
                            db-list-done-tasks backend (:request-id ctx) (:subject principal) q-low page limit
                      Result :ok $ ok-json $ JsonValue :object
                        {}
                          |ok $ JsonValue :bool true
                          |tasks $ JsonValue :array $ .map page-tasks task->json
                          |total $ JsonValue :number total
                          |page $ JsonValue :number page
                          |limit $ JsonValue :number limit
        'make-list-tasks-handler $ %{} 'CodeEntry $ :code
          quote $ defn make-list-tasks-handler (backend)
            fn-type $ Fn UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  tasks $ unid-res (:request-id ctx)
                    db-list-tasks backend (:request-id ctx) (:subject principal)
                let
                    done-count $ match
                      db-count-done-tasks backend (:request-id ctx) (:subject principal) |
                      (:ok n) n
                      (:err _) 0
                  Result :ok $ ok-json $ JsonValue :object
                    {}
                      |ok $ JsonValue :bool true
                      |tasks $ JsonValue :array $ .map tasks task->json
                      |done_count $ JsonValue :number done-count
        'make-login-handler $ %{} 'CodeEntry $ :code
          quote $ defn make-login-handler (cfg backend)
            fn-type $ Fn AppConfig UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            result-handler $ fn (ctx)
              fn-type $ Fn WebContext
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  doc $ read-json-body (:request ctx) 16384
                  obj $ require-json-object doc
                  raw-username $ json-req-str obj |username
                  username $ or-bad-request $ normalize-username raw-username
                  password $ json-req-str obj |password
                  user-opt $ unid-res (:request-id ctx)
                    db-find-user-by-username backend (:request-id ctx) username
                  user $ option-or-err user-opt $ unauthorized "|invalid username or password"
                  valid? $ map-err->api-error
                    verify-password password $ :password-hash user
                    fn (msg)
                      fn-type $ Fn String $ -> ApiError
                      internal-error $ str "|password verification error: " msg
                  _ $ if valid? (Result :ok &unit)
                    Result :err $ unauthorized "|invalid username or password"
                issue-auth-response cfg ctx (assert-type 200 UInt16) user
        'make-logout-handler $ %{} 'CodeEntry $ :code
          quote $ defn make-logout-handler (cfg)
            fn-type $ Fn AppConfig $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            fn (ctx)
              fn-type $ Fn WebContext (-> HttpResponse) (:features :io)
              let
                  clr-hdr $ clear-cookie-header (:cookie-name cfg) (session-cookie-spec cfg)
                  body $ JsonValue :object $ {}
                    |ok $ JsonValue :bool true
                    |request_id $ JsonValue :string $ :request-id ctx
                with-header (ok-json body) (:name clr-hdr) (:value clr-hdr)
        'make-me-handler $ %{} 'CodeEntry $ :code
          quote $ defn make-me-handler (backend)
            fn-type $ Fn UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  user-opt $ unid-res (:request-id ctx)
                    db-find-user-by-username backend (:request-id ctx) (:subject principal)
                  user $ option-or-err user-opt $ unauthorized "|user not found"
                Result :ok $ ok-json $ JsonValue :object
                  {}
                    |ok $ JsonValue :bool true
                    |user $ user->public-json user
        'make-qr-exchange-handler $ %{} 'CodeEntry $ :code
          quote $ defn make-qr-exchange-handler (cfg backend)
            fn-type $ Fn AppConfig UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            result-handler $ fn (ctx)
              fn-type $ Fn WebContext
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  doc $ read-json-body (:request ctx) 16384
                  obj $ require-json-object doc
                  raw-token $ json-req-str obj |token
                  username $ map-err->api-error
                    verify-qr-login-token (:session-key cfg) raw-token $ now-epoch-ms
                    fn (_msg)
                      fn-type $ Fn String $ -> ApiError
                      unauthorized "|invalid or expired QR login token"
                  user-opt $ unid-res (:request-id ctx)
                    db-find-user-by-username backend (:request-id ctx) username
                  user $ option-or-err user-opt $ unauthorized "|user not found"
                issue-auth-response cfg ctx (assert-type 200 UInt16) user
        'make-qr-token-handler $ %{} 'CodeEntry $ :code
          quote $ defn make-qr-token-handler (cfg)
            fn-type $ Fn AppConfig $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let
                  now-ms $ now-epoch-ms
                  ttl-ms 120000
                let?
                    qr-token $ map-err->api-error
                      issue-qr-login-token (:session-key cfg) (:subject principal) now-ms ttl-ms
                      fn (msg)
                        fn-type $ Fn String $ -> ApiError
                        internal-error $ str "|QR login token issue error: " msg
                  Result :ok $ ok-json $ JsonValue :object
                    {}
                      |ok $ JsonValue :bool true
                      |token $ JsonValue :string qr-token
                      |expires_in_ms $ JsonValue :number ttl-ms
                      |expires_at_ms $ JsonValue :number $ + now-ms ttl-ms
        'make-register-handler $ %{} 'CodeEntry $ :code
          quote $ defn make-register-handler (cfg backend)
            fn-type $ Fn AppConfig UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            result-handler $ fn (ctx)
              fn-type $ Fn WebContext
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  expected-invite $ option-or-err (:invite-code cfg)
                    forbidden "|registration is closed: APP_INVITE_CODE is not configured"
                  doc $ read-json-body (:request ctx) 16384
                  obj $ require-json-object doc
                  provided-invite $ map-err->api-error (json-req-str obj |invite_code)
                    fn (_)
                      fn-type $ Fn ApiError $ -> ApiError
                      forbidden "|invite_code is required"
                  _ $ if (verify-shared-secret expected-invite provided-invite) (Result :ok &unit)
                    Result :err $ forbidden "|invalid invite_code"
                  raw-username $ json-req-str obj |username
                  username $ or-bad-request $ normalize-username raw-username
                  raw-password $ json-req-str obj |password
                  password $ or-bad-request $ validate-password raw-password
                  raw-nick-str $ json-opt-str obj |nickname |
                let
                    raw-nick $ .trim raw-nick-str "| "
                    nickname $ if (.empty? raw-nick) username raw-nick
                  let?
                      phc $ map-err->api-error (hash-password password)
                        fn (msg)
                          fn-type $ Fn String $ -> ApiError
                          internal-error $ str "|Argon2id error: " msg
                      saved-user $ unid-res (:request-id ctx)
                        db-insert-user backend (:request-id ctx) username nickname phc $ now-epoch-ms
                    issue-auth-response cfg ctx (assert-type 201 UInt16) saved-user
        'make-update-task-handler $ %{} 'CodeEntry $ :code
          quote $ defn make-update-task-handler (backend)
            fn-type $ Fn UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  tid $ or-bad-request $ parse-route-id ctx
                  doc $ read-json-body (:request ctx) 16384
                  obj $ require-json-object doc
                  existing-opt $ unid-res (:request-id ctx)
                    db-find-owner-task backend (:request-id ctx) tid $ :subject principal
                  existing $ option-or-err existing-opt $ not-found "|task not found"
                  raw-text $ json-opt-str obj |text $ :text existing
                  text $ or-bad-request $ validate-task-text raw-text
                  raw-group $ json-opt-str obj |group_name $ :group-name existing
                  group-name $ or-bad-request $ validate-group-name raw-group
                  sort-order $ json-opt-int obj |sort_order $ :sort-order existing
                  updated-opt $ unid-res (:request-id ctx)
                    db-update-task backend (:request-id ctx) tid (:subject principal) text group-name sort-order $ now-epoch-ms
                  updated $ option-or-err updated-opt $ not-found "|task not found"
                Result :ok $ ok-json $ JsonValue :object
                  {}
                    |ok $ JsonValue :bool true
                    |task $ task->json updated
        'now-epoch-ms $ %{} 'CodeEntry $ :code
          quote $ defn now-epoch-ms ()
            fn-type $ Fn (-> Number) (:features :io)
            floor $ unix-time-ms
        'parse-route-id $ %{} 'CodeEntry $ :code
          quote $ defn parse-route-id (ctx)
            fn-type $ Fn WebContext $ -> (Result Number String)
            match (route-param ctx |id)
              (:none) (Result :err "|missing ':id' route parameter")
              (:some raw-id)
                match (parse-strict-int raw-id)
                  (:err msg)
                    Result :err $ str "|invalid id: " msg
                  (:ok n)
                    if (< n 1) (Result :err "|id must be a positive integer") (Result :ok n)
        'reload! $ %{} 'CodeEntry $ :code
          quote $ defn reload! ()
            fn-type $ Fn $ -> Unit
            , &unit
        'session-cookie-spec $ %{} 'CodeEntry $ :code
          quote $ defn session-cookie-spec (cfg)
            fn-type $ Fn AppConfig $ -> CookieSpec
            CookieSpec :path |/ :max-age (Some 2592000) :http-only true :secure
              not $ :dev-mode cfg
              , :same-site $ SameSite :lax
        'unid-res $ %{} 'CodeEntry $ :code
          quote $ defn unid-res (req-id res)
            fn-type $ Fn String (Result T UnidError)
              -> $ Result T ApiError
              :generics T
            map-err->api-error res $ fn (err)
              fn-type $ Fn UnidError $ -> ApiError
              unid-error->api-error err req-id
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.http $ :require
          app.wasi.config :refer $ AppConfig load-app-config
          app.wasi.db :refer $ db-count-done-tasks db-create-task db-delete-task db-find-owner-task db-find-user-by-username db-health db-insert-user db-list-done-tasks db-list-tasks db-update-task unid-error->api-error woodenlist-wasi-backend
          app.wasi.domain :refer $ TaskRecord UserRecord normalize-username task->json user->public-json validate-group-name validate-password validate-task-text
          calcit.web.auth :refer $ AuthPrincipal hash-password issue-qr-login-token seal-session sign-jwt-hs256 verify-password verify-qr-login-token verify-shared-secret
          calcit.web.http :refer $ ApiError CookieSpec SameSite ascii-lower clear-cookie-header created-json error-response forbidden internal-error json-opt-int json-opt-str json-req-str json-response map-err->api-error not-found ok-json option-or-err or-bad-request parse-strict-int query-first query-int read-json-body require-json-object set-cookie-header unauthorized with-header
          calcit.web.router :refer $ CorsConfig Route WebContext authed-handler bearer-or-cookie-auth-middleware cors-middleware result-handler route-param security-headers-middleware serve-http wrap-routes
          unionid.client :refer $ UnidBackend
          unionid.protocol :refer $ UnidError
    'app.wasi.web $ %{} 'FileEntry
      :defs $ {}
        '*store $ %{} 'CodeEntry
          :code $ quote $ defref *store initial-store
          :schema $ quote $ Ref AppStore
        'bootstrap-session! $ %{} 'CodeEntry $ :code
          quote $ defn bootstrap-session! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            load-health!
            fetch-me! $ fn (res)
              fn-type $ Fn
                Result (Option AuthUser) String
                -> Unit
                :features :io :js-ffi :state
              match res
                (:err msg)
                  do
                    reset! *store $ -> @*store (.assoc :bootstrapping? false)
                      .assoc :error-msg $ Some msg
                    render-app!
                (:ok user-opt)
                  match user-opt
                    (:none)
                      do
                        reset! *store $ -> @*store (.assoc :bootstrapping? false) (.assoc :user None)
                        render-app!
                    (:some user) (on-authenticated! user None)
              , &unit
            , &unit
        'dispatch! $ %{} 'CodeEntry $ :code
          quote $ defn dispatch! (op)
            fn-type $ Fn WebOp (-> Unit) (:features :io :js-ffi :state)
            match op
              (:submit-auth) (handle-submit-auth!)
              (:logout) (handle-logout!)
              (:submit-new-task) (handle-submit-new-task!)
              (:save-edit-task) (handle-save-edit-task!)
              (:move-task tid group-name) (handle-move-task! tid group-name)
              (:delete-task tid) (handle-delete-task! tid)
              (:set-tab tab)
                do
                  reset! *store $ apply-draft-op @*store $ WebOp :set-tab tab
                  render-app!
                  match tab
                    (:done)
                      let
                          s @*store
                        if
                          not $ :done-loaded? s
                          load-done-tasks! 0 $ :done-query s
                          , &unit
                    _ &unit
              (:search-done)
                load-done-tasks! 0 $ :done-query @*store
              (:clear-done-query) (load-done-tasks! 0 |)
              (:set-done-page p)
                load-done-tasks! p $ :done-query @*store
              (:refresh-all)
                do (load-tasks!) (load-health!)
                  let
                      s @*store
                    if (:done-loaded? s)
                      load-done-tasks! (:done-page s) (:done-query s)
                      , &unit
              _ $ do
                reset! *store $ apply-draft-op @*store op
                render-app!
            , &unit
        'handle-delete-task! $ %{} 'CodeEntry $ :code
          quote $ defn handle-delete-task! (tid)
            fn-type $ Fn Number (-> Unit) (:features :io :js-ffi :state)
            reset! *store $ -> @*store (.assoc :busy? true) (.assoc :error-msg None) (.assoc :notice-msg None)
            render-app!
            delete-task! tid $ fn (res)
              fn-type $ Fn (Result Unit String) (-> Unit) (:features :io :js-ffi :state)
              match res
                (:err msg) (set-error! msg)
                (:ok _)
                  do
                    reset! *store $ -> @*store (.assoc :editing-task-id None) (.assoc :editing-text |)
                    load-tasks!
                    let
                        s @*store
                      if (:done-loaded? s)
                        load-done-tasks! (:done-page s) (:done-query s)
                        , &unit
              , &unit
            , &unit
        'handle-logout! $ %{} 'CodeEntry $ :code
          quote $ defn handle-logout! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            reset! *store $ -> @*store (.assoc :busy? true) (.assoc :error-msg None) (.assoc :notice-msg None)
            render-app!
            submit-logout! $ fn (res)
              fn-type $ Fn (Result Unit String) (-> Unit) (:features :io :js-ffi :state)
              match res
                (:err msg) (set-error! msg)
                (:ok _)
                  do
                    reset! *store $ -> initial-store (.assoc :bootstrapping? false)
                      .assoc :health $ :health @*store
                      .assoc :notice-msg $ Some "|已退出登录"
                    render-app!
              , &unit
            , &unit
        'handle-move-task! $ %{} 'CodeEntry $ :code
          quote $ defn handle-move-task! (tid group-name)
            fn-type $ Fn Number String (-> Unit) (:features :io :js-ffi :state)
            reset! *store $ -> @*store (.assoc :busy? true) (.assoc :error-msg None) (.assoc :notice-msg None)
            render-app!
            update-task! tid None (Some group-name)
              fn (res)
                fn-type $ Fn (Result TaskRecord String) (-> Unit) (:features :io :js-ffi :state)
                match res
                  (:err msg) (set-error! msg)
                  (:ok _)
                    do (load-tasks!)
                      let
                          s @*store
                        if (:done-loaded? s)
                          load-done-tasks! (:done-page s) (:done-query s)
                          , &unit
                , &unit
            , &unit
        'handle-save-edit-task! $ %{} 'CodeEntry $ :code
          quote $ defn handle-save-edit-task! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            let
                s @*store
                text $ .trim (:editing-text s) "| "
              match (:editing-task-id s)
                (:none) &unit
                (:some tid)
                  if (.empty? text) (set-error! "|任务内容不能为空")
                    do
                      reset! *store $ -> s (.assoc :busy? true) (.assoc :error-msg None) (.assoc :notice-msg None)
                      render-app!
                      update-task! tid (Some text) None $ fn (res)
                        fn-type $ Fn (Result TaskRecord String) (-> Unit) (:features :io :js-ffi :state)
                        match res
                          (:err msg) (set-error! msg)
                          (:ok _)
                            do
                              reset! *store $ -> @*store (.assoc :editing-task-id None) (.assoc :editing-text |)
                                .assoc :notice-msg $ Some "|已更新任务"
                              load-tasks!
                        , &unit
            , &unit
        'handle-submit-auth! $ %{} 'CodeEntry $ :code
          quote $ defn handle-submit-auth! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            let
                s @*store
              reset! *store $ -> s (.assoc :busy? true) (.assoc :error-msg None) (.assoc :notice-msg None)
              render-app!
              submit-auth! (:auth-mode s) (:username-draft s) (:password-draft s) (:invite-code-draft s) (:nickname-draft s)
                fn (res)
                  fn-type $ Fn (Result AuthUser String) (-> Unit) (:features :io :js-ffi :state)
                  match res
                    (:err msg) (set-error! msg)
                    (:ok user)
                      on-authenticated! user $ Some "|已登录"
                  , &unit
            , &unit
        'handle-submit-new-task! $ %{} 'CodeEntry $ :code
          quote $ defn handle-submit-new-task! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            let
                s @*store
                text $ .trim (:composer-text s) "| "
                target-group $ match (:active-tab s)
                  (:pending) |pending
                  _ |working
              if (.empty? text) (set-error! "|请输入任务内容")
                do
                  reset! *store $ -> s (.assoc :busy? true) (.assoc :error-msg None) (.assoc :notice-msg None)
                  render-app!
                  create-task! text target-group $ fn (res)
                    fn-type $ Fn (Result TaskRecord String) (-> Unit) (:features :io :js-ffi :state)
                    match res
                      (:err msg) (set-error! msg)
                      (:ok _)
                        do
                          reset! *store $ -> @*store $ .assoc :composer-text |
                          load-tasks!
                    , &unit
            , &unit
        'load-done-tasks! $ %{} 'CodeEntry $ :code
          quote $ defn load-done-tasks! (page q)
            fn-type $ Fn Number String (-> Unit) (:features :io :js-ffi :state)
            let
                lim $ :done-limit @*store
                safe-page $ if (< page 0) 0 page
              reset! *store $ -> @*store (.assoc :done-loading? true) (.assoc :done-page safe-page) (.assoc :done-query q) (.assoc :error-msg None)
              render-app!
              fetch-done-tasks! safe-page lim q $ fn (res)
                fn-type $ Fn (Result DoneTasksPage String) (-> Unit) (:features :io :js-ffi :state)
                match res
                  (:err msg)
                    do
                      reset! *store $ -> @*store $ .assoc :done-loading? false
                      set-error! msg
                  (:ok page-data)
                    let
                        s0 $ -> @*store (.assoc :done-loading? false) (.assoc :done-loaded? true)
                          .assoc :done-tasks $ :tasks page-data
                          .assoc :done-total $ :total page-data
                          .assoc :done-page $ :page page-data
                          .assoc :done-limit $ :limit page-data
                        s1 $ if
                          .empty? $ .trim q "| "
                          .assoc s0 :done-count $ :total page-data
                          , s0
                      reset! *store s1
                      render-app!
                , &unit
            , &unit
        'load-health! $ %{} 'CodeEntry $ :code
          quote $ defn load-health! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            fetch-health! $ fn (res)
              fn-type $ Fn (Result HealthInfo String) (-> Unit) (:features :io :js-ffi :state)
              match res
                (:err _) &unit
                (:ok h)
                  do
                    reset! *store $ .assoc @*store :health $ Some h
                    render-app!
              , &unit
            , &unit
        'load-tasks! $ %{} 'CodeEntry $ :code
          quote $ defn load-tasks! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            fetch-tasks! $ fn (res)
              fn-type $ Fn (Result ActiveTasksPage String) (-> Unit) (:features :io :js-ffi :state)
              match res
                (:err msg) (set-error! msg)
                (:ok payload)
                  do
                    reset! *store $ -> @*store (.assoc :busy? false)
                      .assoc :tasks $ :tasks payload
                      .assoc :done-count $ :done-count payload
                    render-app!
              , &unit
            , &unit
        'main! $ %{} 'CodeEntry $ :code
          quote $ defn main! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            render-app!
            bootstrap-session!
        'mount-target $ %{} 'CodeEntry $ :code
          quote $ defn mount-target ()
            fn-type $ Fn (-> DomElement) (:features :js-ffi)
            .unwrap $ query-selector |#app
        'on-authenticated! $ %{} 'CodeEntry $ :code
          quote $ defn on-authenticated! (user notice)
            fn-type $ Fn AuthUser (Option String) (-> Unit) (:features :io :js-ffi :state)
            reset! *store $ -> @*store (.assoc :bootstrapping? false) (.assoc :busy? false)
              .assoc :user $ Some user
              .assoc :password-draft |
              .assoc :invite-code-draft |
              .assoc :error-msg None
              .assoc :notice-msg notice
            render-app!
            load-tasks!
            load-health!
            , &unit
        'reload! $ %{} 'CodeEntry $ :code
          quote $ defn reload! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            clear-cache!
            render-app!
        'render-app! $ %{} 'CodeEntry $ :code
          quote $ defn render-app! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            render-with! (mount-target)
              fn () $ comp-app @*store
              , dispatch!
            , &unit
        'set-error! $ %{} 'CodeEntry $ :code
          quote $ defn set-error! (msg)
            fn-type $ Fn String (-> Unit) (:features :io :js-ffi :state)
            reset! *store $ -> @*store (.assoc :busy? false)
              .assoc :error-msg $ Some msg
              .assoc :notice-msg None
            render-app!
            , &unit
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.web $ :require
          app.wasi.domain :refer $ AuthUser HealthInfo TaskRecord
          app.wasi.web-api :refer $ create-task! delete-task! fetch-done-tasks! fetch-health! fetch-me! fetch-tasks! submit-auth! submit-logout! update-task!
          app.wasi.web-types :refer $ ActiveTasksPage AppStore DoneTasksPage TabKind WebOp apply-draft-op initial-store
          app.wasi.web-ui :refer $ comp-app
          respo.core :refer $ clear-cache! render-with!
          respo.dom :refer $ DomElement
          respo.ffi.browser :refer $ query-selector
    'app.wasi.web-api $ %{} 'FileEntry
      :defs $ {}
        'create-task! $ %{} 'CodeEntry $ :code
          quote $ defn create-task! (text group-name on-done!)
            fn-type $ Fn String String
              Fn (Result TaskRecord String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            let
                payload $ JsonValue :object $ {}
                  |text $ JsonValue :string text
                  |group_name $ JsonValue :string group-name
              ajax/post-json! |/api/tasks payload $ fn (res)
                fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
                on-done! $ match res
                  (:err err)
                    Result :err $ :message err
                  (:ok doc)
                    let?
                        obj $ expect-json-object doc
                      match (.get obj |task)
                        (:none) (Result :err "|missing task in response")
                        (:some t-doc) (json->task t-doc)
        'delete-task! $ %{} 'CodeEntry $ :code
          quote $ defn delete-task! (id on-done!)
            fn-type $ Fn Number
              Fn (Result Unit String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            ajax/delete-json! (str |/api/tasks/ id)
              fn (res)
                fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
                on-done! $ match res
                  (:err err)
                    Result :err $ :message err
                  (:ok _) (Result :ok &unit)
        'encode-query-val $ %{} 'CodeEntry $ :code
          quote $ defn encode-query-val (s)
            fn-type $ Fn String $ -> String
            -> s (.replace |% |%25) (.replace |& |%26) (.replace |= |%3D) (.replace |# |%23) (.replace |+ |%2B) (.replace |? |%3F) (.replace "| " |%20)
        'fetch-done-tasks! $ %{} 'CodeEntry $ :code
          quote $ defn fetch-done-tasks! (page limit q on-done!)
            fn-type $ Fn Number Number String
              Fn (Result DoneTasksPage String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            let
                trimmed $ .trim q "| "
                base-url $ str |/api/tasks/done?page= page |&limit= limit
                url $ if (.empty? trimmed) base-url $ str base-url |&q= (encode-query-val trimmed)
              ajax/get-json! url $ fn (res)
                fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
                on-done! $ match res
                  (:err err)
                    Result :err $ :message err
                  (:ok doc)
                    let?
                        obj $ expect-json-object doc
                        arr $ json-req-array obj |tasks
                        tasks $ json->tasks-loop arr 0 (.len arr) ([])
                        total $ json-req-int obj |total
                        p $ json-req-int obj |page
                        lim $ json-req-int obj |limit
                      Result :ok $ DoneTasksPage :tasks tasks :total total :page p :limit lim
        'fetch-health! $ %{} 'CodeEntry $ :code
          quote $ defn fetch-health! (on-done!)
            fn-type $ Fn
              Fn (Result HealthInfo String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            ajax/get-json! |/health $ fn (res)
              fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
              on-done! $ match res
                (:err err)
                  Result :err $ :message err
                (:ok doc) (json->health-info doc)
        'fetch-me! $ %{} 'CodeEntry $ :code
          quote $ defn fetch-me! (on-done!)
            fn-type $ Fn
              Fn
                Result (Option AuthUser) String
                -> Unit
                :features :io :js-ffi :state
              -> Unit
              :features :io :js-ffi :state
            ajax/get-json! |/api/auth/me $ fn (res)
              fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
              on-done! $ match res
                (:err err)
                  if
                    = (:status err) 401
                    Result :ok None
                    Result :err $ :message err
                (:ok doc)
                  let?
                      obj $ expect-json-object doc
                    match (.get obj |user)
                      (:none) (Result :err "|missing user in /api/auth/me")
                      (:some u-doc)
                        let?
                            u $ json->auth-user u-doc
                          Result :ok $ Some u
        'fetch-tasks! $ %{} 'CodeEntry $ :code
          quote $ defn fetch-tasks! (on-done!)
            fn-type $ Fn
              Fn (Result ActiveTasksPage String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            ajax/get-json! |/api/tasks $ fn (res)
              fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
              on-done! $ match res
                (:err err)
                  Result :err $ :message err
                (:ok doc)
                  let?
                      obj $ expect-json-object doc
                      arr $ json-req-array obj |tasks
                      tasks $ json->tasks-loop arr 0 (.len arr) ([])
                    let
                        done-count $ match (json-req-int obj |done_count)
                          (:ok n) n
                          (:err _) 0
                      Result :ok $ ActiveTasksPage :tasks tasks :done-count done-count
        'submit-auth! $ %{} 'CodeEntry $ :code
          quote $ defn submit-auth! (mode username password invite-code nickname on-done!)
            fn-type $ Fn AuthMode String String String String
              Fn (Result AuthUser String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            let
                url $ match mode
                  (:login) |/api/auth/login
                  (:register) |/api/auth/register
                payload $ match mode
                  (:login)
                    JsonValue :object $ {}
                      |username $ JsonValue :string username
                      |password $ JsonValue :string password
                  (:register)
                    JsonValue :object $ {}
                      |username $ JsonValue :string username
                      |password $ JsonValue :string password
                      |invite_code $ JsonValue :string invite-code
                      |nickname $ JsonValue :string nickname
              ajax/post-json! url payload $ fn (res)
                fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
                on-done! $ match res
                  (:err err)
                    Result :err $ :message err
                  (:ok doc)
                    let?
                        obj $ expect-json-object doc
                      match (.get obj |user)
                        (:none) (Result :err "|missing user in auth response")
                        (:some u-doc) (json->auth-user u-doc)
        'submit-logout! $ %{} 'CodeEntry $ :code
          quote $ defn submit-logout! (on-done!)
            fn-type $ Fn
              Fn (Result Unit String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            ajax/post-json! |/api/auth/logout
              JsonValue :object $ {}
              fn (res)
                fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
                on-done! $ match res
                  (:err err)
                    Result :err $ :message err
                  (:ok _) (Result :ok &unit)
        'update-task! $ %{} 'CodeEntry $ :code
          quote $ defn update-task! (id text-opt group-opt on-done!)
            fn-type $ Fn Number (Option String) (Option String)
              Fn (Result TaskRecord String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            let
                m0 $ {}
                m1 $ match text-opt
                  (:none) m0
                  (:some s)
                    .assoc m0 |text $ JsonValue :string s
                m2 $ match group-opt
                  (:none) m1
                  (:some g)
                    .assoc m1 |group_name $ JsonValue :string g
                payload $ JsonValue :object m2
              ajax/put-json! (str |/api/tasks/ id) payload $ fn (res)
                fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
                on-done! $ match res
                  (:err err)
                    Result :err $ :message err
                  (:ok doc)
                    let?
                        obj $ expect-json-object doc
                      match (.get obj |task)
                        (:none) (Result :err "|missing task in response")
                        (:some t-doc) (json->task t-doc)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.web-api $ :require (js-ffi.ajax :as ajax)
          app.wasi.domain :refer $ AuthUser HealthInfo TaskRecord expect-json-object json->auth-user json->health-info json->task json->tasks-loop json-req-array json-req-int
          app.wasi.web-types :refer $ ActiveTasksPage AuthMode DoneTasksPage
    'app.wasi.web-types $ %{} 'FileEntry
      :defs $ {}
        'ActiveTasksPage $ %{} 'CodeEntry
          :code $ quote $ defstruct ActiveTasksPage
            :tasks $ List TaskRecord
            :done-count Number
          :schema $ quote StructDef
        'AppStore $ %{} 'CodeEntry
          :code $ quote $ defstruct AppStore (:bootstrapping? Bool) (:busy? Bool)
            :user $ Option AuthUser
            :health $ Option HealthInfo
            :active-tab TabKind
            :auth-mode AuthMode
            :username-draft String
            :password-draft String
            :invite-code-draft String
            :nickname-draft String
            :tasks $ List TaskRecord
            :done-count Number
            :done-tasks $ List TaskRecord
            :done-total Number
            :done-page Number
            :done-limit Number
            :done-query String
            :done-loaded? Bool
            :done-loading? Bool
            :composer-text String
            :composer-group String
            :editing-task-id $ Option Number
            :editing-text String
            :error-msg $ Option String
            :notice-msg $ Option String
          :schema $ quote StructDef
        'AuthMode $ %{} 'CodeEntry
          :code $ quote $ defenum AuthMode (:login) (:register)
          :schema $ quote EnumDef
        'DoneTasksPage $ %{} 'CodeEntry
          :code $ quote $ defstruct DoneTasksPage
            :tasks $ List TaskRecord
            :total Number
            :page Number
            :limit Number
          :schema $ quote StructDef
        'TabKind $ %{} 'CodeEntry
          :code $ quote $ defenum TabKind (:working) (:pending) (:done) (:account)
          :schema $ quote EnumDef
        'WebOp $ %{} 'CodeEntry
          :code $ quote $ defenum WebOp (:set-tab TabKind) (:set-auth-mode AuthMode) (:set-username String) (:set-password String) (:set-invite-code String) (:set-nickname String) (:submit-auth) (:logout) (:set-composer-text String) (:set-composer-group String) (:submit-new-task) (:start-edit-task TaskRecord) (:set-edit-text String) (:cancel-edit-task) (:save-edit-task) (:move-task Number String) (:delete-task Number) (:set-done-query String) (:search-done) (:clear-done-query) (:set-done-page Number) (:refresh-all) (:clear-banner)
          :schema $ quote EnumDef
        'apply-draft-op $ %{} 'CodeEntry $ :code
          quote $ defn apply-draft-op (store op)
            fn-type $ Fn AppStore WebOp $ -> AppStore
            match op
              (:set-tab tab)
                let
                    next-group $ match tab
                      (:pending) |pending
                      (:working) |working
                      _ $ :composer-group store
                  -> store (.assoc :active-tab tab) (.assoc :composer-group next-group) (.assoc :error-msg None) (.assoc :notice-msg None)
              (:set-auth-mode m)
                -> store (.assoc :auth-mode m) (.assoc :error-msg None) (.assoc :notice-msg None)
              (:set-username s) (.assoc store :username-draft s)
              (:set-password s) (.assoc store :password-draft s)
              (:set-invite-code s) (.assoc store :invite-code-draft s)
              (:set-nickname s) (.assoc store :nickname-draft s)
              (:set-composer-text s) (.assoc store :composer-text s)
              (:set-composer-group g) (.assoc store :composer-group g)
              (:start-edit-task task)
                -> store
                  .assoc :editing-task-id $ Some $ :id task
                  .assoc :editing-text $ :text task
                  .assoc :error-msg None
              (:set-edit-text s) (.assoc store :editing-text s)
              (:cancel-edit-task)
                -> store (.assoc :editing-task-id None) (.assoc :editing-text |)
              (:set-done-query s) (.assoc store :done-query s)
              (:clear-banner)
                -> store (.assoc :error-msg None) (.assoc :notice-msg None)
              _ store
        'initial-store $ %{} 'CodeEntry $ :code
          quote $ def initial-store $ AppStore :bootstrapping? true :busy? false :user None :health None :active-tab (TabKind :working) :auth-mode (AuthMode :login) :username-draft | :password-draft | :invite-code-draft | :nickname-draft | :tasks ([]) :done-count 0 :done-tasks ([]) :done-total 0 :done-page 0 :done-limit 40 :done-query | :done-loaded? false :done-loading? false :composer-text | :composer-group |working :editing-task-id None :editing-text | :error-msg None :notice-msg None
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.web-types $ :require
          app.wasi.domain :refer $ AuthUser HealthInfo TaskRecord
    'app.wasi.web-ui $ %{} 'FileEntry
      :defs $ {}
        'QrLoginWindowHost $ %{} 'CodeEntry
          :code $ quote $ deftrait QrLoginWindowHost
            .show-qr-login! $ Fn app.wasi.web-ui/QrLoginWindowHost (-> Unit) (:features :io :js-ffi)
            .scan-qr-login! $ Fn app.wasi.web-ui/QrLoginWindowHost (-> Unit) (:features :io :js-ffi)
          :ffi $ {} (:backend :js) (:kind :external-object)
            :names $ {} (:scan-qr-login! |__topixScanQrLogin) (:show-qr-login! |__topixShowQrLogin)
          :schema $ quote Trait
        'build-task-cards-loop $ %{} 'CodeEntry $ :code
          quote $ defn build-task-cards-loop (tasks store idx n acc)
            fn-type $ Fn (List TaskRecord) AppStore Number Number (List ChildPair)
              -> $ List ChildPair
              :features :js-ffi
            if (>= idx n) acc $ match (.get tasks idx)
              (:none) acc
              (:some task)
                let
                    pair $ keyed-element
                      str |task- $ :id task
                      comp-task-card task store
                  recur tasks store (+ idx 1) n $ .append acc pair
        'comp-account-tab $ %{} 'CodeEntry $ :code
          quote $ defn comp-account-tab (store user)
            fn-type $ Fn AppStore AuthUser (-> Element) (:features :js-ffi)
            let
                tasks $ :tasks store
                n-working $ .len $ tasks-in-group tasks |working
                n-pending $ .len $ tasks-in-group tasks |pending
                n-done $ :done-count store
              div
                {} $ :class-name "|card account-card"
                div $ {} (:class-name |card-title) (:inner-text "|我的账号")
                div
                  {} $ :class-name |row-wrap
                  span $ {} (:class-name |pill)
                    :inner-text $ str |@ $ :username user
                  span $ {} (:class-name |pill)
                    :inner-text $ str "|昵称：" $ :nickname user
                div
                  {} $ :class-name |row-wrap
                  span $ {} (:class-name |pill)
                    :inner-text $ str "|进行中：" n-working
                  span $ {} (:class-name |pill)
                    :inner-text $ str "|待办：" n-pending
                  span $ {} (:class-name |pill)
                    :inner-text $ str "|已完成：" n-done
                match (:health store)
                  (:none)
                    div $ {} (:class-name |card-sub) (:inner-text "|服务状态检测中...")
                  (:some h)
                    div
                      {} $ :class-name |row-wrap
                      span $ {} (:class-name |pill)
                        :inner-text $ str "|服务：" (:service h)
                          if (:ok h) "| 正常" "| 异常"
                      span $ {} (:class-name |pill)
                        :inner-text $ if (:db-ok h) "|Unionid 数据库已连接" "|数据库异常"
                div
                  {} $ :class-name |row-wrap
                  button $ {} (:class-name "|btn btn-primary")
                    :disabled $ :busy? store
                    :inner-text "|手机扫码登录"
                    :on-click open-qr-login-modal!
                  button $ {} (:class-name |btn)
                    :disabled $ :busy? store
                    :inner-text "|刷新数据"
                    :on-click $ on-op $ WebOp :refresh-all
                  button $ {} (:class-name "|btn btn-danger")
                    :disabled $ :busy? store
                    :inner-text "|退出登录"
                    :on-click $ on-op $ WebOp :logout
        'comp-active-tab $ %{} 'CodeEntry $ :code
          quote $ defn comp-active-tab (store group-name empty-hint)
            fn-type $ Fn AppStore String String (-> Element) (:features :js-ffi)
            let
                items $ tasks-in-group (:tasks store) group-name
              div
                {} $ :class-name |feed-col
                comp-composer store
                if (.empty? items)
                  div $ {} (:class-name |empty-state) (:inner-text empty-hint)
                  keyed->
                    {} $ :class-name |task-list
                    build-task-cards-loop items store 0 (.len items) ([])
        'comp-app $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-app (store)
            div
              {} $ :class-name |app-root
              comp-topbar store
              div
                {} $ :class-name |app-shell
                comp-banners store
                if (:bootstrapping? store)
                  div $ {} (:class-name |empty-state) (:inner-text "|正在恢复会话...")
                  match (:user store)
                    (:none) (comp-auth-panel store)
                    (:some user)
                      div
                        {} $ :class-name |main-content
                        match (:active-tab store)
                          (:working) (comp-active-tab store |working "|暂无进行中的任务，在上方快速添加一条吧")
                          (:pending) (comp-active-tab store |pending "|待办清单很清爽，随时把计划先记在这里")
                          (:done) (comp-done-tab store)
                          (:account) (comp-account-tab store user)
                        comp-mobile-tabbar store
          :schema $ quote $ Fn AppStore (-> Component) (:features :js-ffi)
        'comp-auth-panel $ %{} 'CodeEntry $ :code
          quote $ defn comp-auth-panel (store)
            fn-type $ Fn AppStore (-> Element) (:features :js-ffi)
            let
                register? $ match (:auth-mode store)
                  (:register) true
                  (:login) false
              div
                {} $ :class-name |auth-wrap
                div
                  {} $ :class-name |card
                  div
                    {} $ :class-name |auth-hero
                    span $ {} $ :class-name |auth-logo
                    div $ {} (:class-name |card-title) (:inner-text "|Woodenlist · 个人任务清单")
                    div $ {} (:class-name |card-sub) (:inner-text "|进行中 · 待办 · 已完成 · 私密隔离 · 邀请码注册")
                  div
                    {} $ :class-name |segmented
                    button $ {}
                      :class-name $ if (not register?) "|seg-btn seg-btn-active" |seg-btn
                      :inner-text "|登录"
                      :on-click $ on-op $ WebOp :set-auth-mode (AuthMode :login)
                    button $ {}
                      :class-name $ if register? "|seg-btn seg-btn-active" |seg-btn
                      :inner-text "|邀请码注册"
                      :on-click $ on-op $ WebOp :set-auth-mode (AuthMode :register)
                  div
                    {} $ :class-name |field
                    span $ {} (:class-name |field-label) (:inner-text "|用户名")
                    input $ {} (:class-name |input) (:placeholder "|2~32位字符，不含空格")
                      :value $ :username-draft store
                      :on-input $ fn (e d!)
                        fn-type $ Fn RespoEvent
                          Fn WebOp (-> Unit) (:features :io :state)
                          -> Unit
                          :features :io :js-ffi :state
                        d! $ WebOp :set-username $ read-event-value e
                  div
                    {} $ :class-name |field
                    span $ {} (:class-name |field-label) (:inner-text "|密码")
                    input $ {} (:class-name |input) (:type |password) (:placeholder "|至少 8 位密码")
                      :value $ :password-draft store
                      :on-input $ fn (e d!)
                        fn-type $ Fn RespoEvent
                          Fn WebOp (-> Unit) (:features :io :state)
                          -> Unit
                          :features :io :js-ffi :state
                        d! $ WebOp :set-password $ read-event-value e
                  if register?
                    div
                      {} $ :style $ {} (:display |flex) (:flex-direction |column) (:gap |12px)
                      div
                        {} $ :class-name |field
                        span $ {} (:class-name |field-label) (:inner-text "|邀请码")
                        input $ {} (:class-name |input) (:placeholder "|请输入邀请码")
                          :value $ :invite-code-draft store
                          :on-input $ fn (e d!)
                            fn-type $ Fn RespoEvent
                              Fn WebOp (-> Unit) (:features :io :state)
                              -> Unit
                              :features :io :js-ffi :state
                            d! $ WebOp :set-invite-code $ read-event-value e
                      div
                        {} $ :class-name |field
                        span $ {} (:class-name |field-label) (:inner-text "|昵称（可选）")
                        input $ {} (:class-name |input) (:placeholder "|展示昵称，默认同用户名")
                          :value $ :nickname-draft store
                          :on-input $ fn (e d!)
                            fn-type $ Fn RespoEvent
                              Fn WebOp (-> Unit) (:features :io :state)
                              -> Unit
                              :features :io :js-ffi :state
                            d! $ WebOp :set-nickname $ read-event-value e
                    span $ {}
                  button $ {} (:class-name "|btn btn-primary")
                    :disabled $ :busy? store
                    :inner-text $ if (:busy? store) "|提交中..." $ if register? "|使用邀请码注册" "|登录"
                    :on-click $ on-op $ WebOp :submit-auth
                  button $ {} (:class-name |btn)
                    :disabled $ :busy? store
                    :inner-text "|扫码登录"
                    :on-click open-qr-scan-modal!
        'comp-banners $ %{} 'CodeEntry $ :code
          quote $ defn comp-banners (store)
            fn-type $ Fn AppStore $ -> Element
            div
              {} $ :style $ {} (:display |flex) (:flex-direction |column) (:gap |8px)
              match (:error-msg store)
                (:none)
                  span $ {}
                (:some msg)
                  div
                    {} $ :class-name "|banner banner-err"
                    span $ {} $ :inner-text msg
                    button $ {} (:class-name "|btn btn-sm") (:inner-text "|关闭")
                      :on-click $ on-op $ WebOp :clear-banner
              match (:notice-msg store)
                (:none)
                  span $ {}
                (:some msg)
                  div
                    {} $ :class-name "|banner banner-ok"
                    span $ {} $ :inner-text msg
                    button $ {} (:class-name "|btn btn-sm") (:inner-text "|好")
                      :on-click $ on-op $ WebOp :clear-banner
        'comp-composer $ %{} 'CodeEntry $ :code
          quote $ defn comp-composer (store)
            fn-type $ Fn AppStore (-> Element) (:features :js-ffi)
            let
                busy? $ :busy? store
                placeholder $ match (:active-tab store)
                  (:pending) "|添加一条待办..."
                  _ "|添加一条进行中的任务..."
              div
                {} $ :class-name |composer-bar
                input $ {} (:class-name |composer-input) (:placeholder placeholder)
                  :value $ :composer-text store
                  :on-input $ fn (e d!)
                    fn-type $ Fn RespoEvent
                      Fn WebOp (-> Unit) (:features :io :state)
                      -> Unit
                      :features :io :js-ffi :state
                    d! $ WebOp :set-composer-text $ read-event-value e
                  :on-keydown $ fn (e d!)
                    fn-type $ Fn RespoEvent
                      Fn WebOp (-> Unit) (:features :io :state)
                      -> Unit
                      :features :io :js-ffi :state
                    if (event-enter? e)
                      d! $ WebOp :submit-new-task
                      , &unit
                button $ {} (:class-name "|btn btn-primary btn-compact") (:disabled busy?)
                  :inner-text $ if busy? |... "|添加"
                  :on-click $ on-op $ WebOp :submit-new-task
        'comp-done-tab $ %{} 'CodeEntry $ :code
          quote $ defn comp-done-tab (store)
            fn-type $ Fn AppStore (-> Element) (:features :js-ffi)
            let
                items $ :done-tasks store
                total $ :done-total store
                page $ :done-page store
                lim $ :done-limit store
                loading? $ :done-loading? store
                q $ :done-query store
                has-q? $ not $ .empty? (.trim q "| ")
                total-pages $ if (<= total 0) 1 $ ceil (/ total lim)
              div
                {} $ :class-name |feed-col
                div
                  {} $ :class-name |done-toolbar
                  span $ {} (:class-name |feed-count)
                    :inner-text $ if loading? "|加载中..." $ str "|共 " total "| 条"
                  div
                    {} $ :class-name |done-search-wrap
                    input $ {} (:class-name |search-input) (:placeholder "|搜索已完成...") (:value q)
                      :on-input $ fn (e d!)
                        fn-type $ Fn RespoEvent
                          Fn WebOp (-> Unit) (:features :io :state)
                          -> Unit
                          :features :io :js-ffi :state
                        d! $ WebOp :set-done-query $ read-event-value e
                      :on-keydown $ fn (e d!)
                        fn-type $ Fn RespoEvent
                          Fn WebOp (-> Unit) (:features :io :state)
                          -> Unit
                          :features :io :js-ffi :state
                        if (event-enter? e)
                          d! $ WebOp :search-done
                          , &unit
                    button $ {} (:class-name |action-link) (:disabled loading?) (:inner-text "|搜索")
                      :on-click $ on-op $ WebOp :search-done
                    if has-q?
                      button $ {} (:class-name |action-link) (:disabled loading?) (:inner-text "|清除")
                        :on-click $ on-op $ WebOp :clear-done-query
                      span $ {}
                if (> total-pages 1) (comp-pager page total-pages loading?)
                  span $ {}
                cond
                    and loading? $ .empty? items
                    div $ {} (:class-name |empty-state) (:inner-text "|正在加载已完成任务...")
                  (.empty? items)
                    div $ {} (:class-name |empty-state)
                      :inner-text $ if has-q? "|没有匹配的已完成任务" "|还没有已完成的任务"
                  true $ keyed->
                    {} $ :class-name |task-list
                    build-task-cards-loop items store 0 (.len items) ([])
                if (> total-pages 1) (comp-pager page total-pages loading?)
                  span $ {}
        'comp-mobile-tabbar $ %{} 'CodeEntry $ :code
          quote $ defn comp-mobile-tabbar (store)
            fn-type $ Fn AppStore $ -> Element
            let
                tasks $ :tasks store
                n-working $ .len $ tasks-in-group tasks |working
                n-pending $ .len $ tasks-in-group tasks |pending
                n-done $ :done-count store
                active $ :active-tab store
              div
                {} $ :class-name |mobile-tabbar
                button
                  {}
                    :class-name $ if
                      tab-eq? active $ TabKind :working
                      , "|tab-btn tab-btn-active" |tab-btn
                    :on-click $ on-op $ WebOp :set-tab (TabKind :working)
                  span $ {} (:class-name |tab-indicator)
                    :inner-text $ str n-working
                  span $ {} $ :inner-text "|进行中"
                button
                  {}
                    :class-name $ if
                      tab-eq? active $ TabKind :pending
                      , "|tab-btn tab-btn-active" |tab-btn
                    :on-click $ on-op $ WebOp :set-tab (TabKind :pending)
                  span $ {} (:class-name |tab-indicator)
                    :inner-text $ str n-pending
                  span $ {} $ :inner-text "|待办"
                button
                  {}
                    :class-name $ if
                      tab-eq? active $ TabKind :done
                      , "|tab-btn tab-btn-active" |tab-btn
                    :on-click $ on-op $ WebOp :set-tab (TabKind :done)
                  span $ {} (:class-name |tab-indicator)
                    :inner-text $ str n-done
                  span $ {} $ :inner-text "|已完成"
                button
                  {}
                    :class-name $ if
                      tab-eq? active $ TabKind :account
                      , "|tab-btn tab-btn-active" |tab-btn
                    :on-click $ on-op $ WebOp :set-tab (TabKind :account)
                  span $ {} (:class-name |tab-indicator) (:inner-text "|我")
                  span $ {} $ :inner-text "|账号"
        'comp-pager $ %{} 'CodeEntry $ :code
          quote $ defn comp-pager (page total-pages loading?)
            fn-type $ Fn Number Number Bool $ -> Element
            let
                prev-disabled? $ or loading? $ <= page 0
                next-disabled? $ or loading? $ >= (+ page 1) total-pages
              div
                {} $ :class-name |pager-bar
                button $ {} (:class-name |action-link) (:disabled prev-disabled?) (:inner-text "|上一页")
                  :on-click $ on-op $ WebOp :set-done-page (- page 1)
                span $ {} (:class-name |pager-info)
                  :inner-text $ str "|第 " (+ page 1) "| / " total-pages "| 页"
                button $ {} (:class-name |action-link) (:disabled next-disabled?) (:inner-text "|下一页")
                  :on-click $ on-op $ WebOp :set-done-page (+ page 1)
        'comp-task-card $ %{} 'CodeEntry $ :code
          quote $ defn comp-task-card (task store)
            fn-type $ Fn TaskRecord AppStore (-> Element) (:features :js-ffi)
            let
                tid $ :id task
                group $ :group-name task
                busy? $ :busy? store
                editing? $ match (:editing-task-id store)
                  (:none) false
                  (:some eid) (= eid tid)
                card-cls $ if (= group |done) "|task-card task-card-done" |task-card
              div
                {} $ :class-name card-cls
                if editing?
                  div
                    {} $ :class-name |task-edit-wrap
                    input $ {} (:class-name |input)
                      :value $ :editing-text store
                      :on-input $ fn (e d!)
                        fn-type $ Fn RespoEvent
                          Fn WebOp (-> Unit) (:features :io :state)
                          -> Unit
                          :features :io :js-ffi :state
                        d! $ WebOp :set-edit-text $ read-event-value e
                      :on-keydown $ fn (e d!)
                        fn-type $ Fn RespoEvent
                          Fn WebOp (-> Unit) (:features :io :state)
                          -> Unit
                          :features :io :js-ffi :state
                        if (event-enter? e)
                          d! $ WebOp :save-edit-task
                          , &unit
                    div
                      {} $ :class-name |task-edit-actions
                      button $ {} (:class-name "|btn btn-primary btn-compact") (:disabled busy?) (:inner-text "|保存")
                        :on-click $ on-op $ WebOp :save-edit-task
                      button $ {} (:class-name |action-link) (:disabled busy?) (:inner-text "|取消")
                        :on-click $ on-op $ WebOp :cancel-edit-task
                  div $ {} (:class-name |task-text)
                    :inner-text $ :text task
                div
                  {} $ :class-name |task-footer
                  span $ {} (:class-name |task-time)
                    :inner-text $ format-time-ms $ :updated-at-ms task
                  div
                    {} $ :class-name |task-actions
                    cond
                        = group |working
                        div
                          {} $ :class-name |task-actions-group
                          button $ {} (:class-name |action-link) (:disabled busy?) (:inner-text "|完成")
                            :on-click $ on-op $ WebOp :move-task tid |done
                          button $ {} (:class-name |action-link) (:disabled busy?) (:inner-text "|转待办")
                            :on-click $ on-op $ WebOp :move-task tid |pending
                          button $ {} (:class-name |action-link) (:disabled busy?) (:inner-text "|编辑")
                            :on-click $ on-op $ WebOp :start-edit-task task
                          button $ {} (:class-name "|action-link action-link-danger") (:disabled busy?) (:inner-text "|删除")
                            :on-click $ on-op $ WebOp :delete-task tid
                      (= group |pending)
                        div
                          {} $ :class-name |task-actions-group
                          button $ {} (:class-name |action-link) (:disabled busy?) (:inner-text "|开始")
                            :on-click $ on-op $ WebOp :move-task tid |working
                          button $ {} (:class-name |action-link) (:disabled busy?) (:inner-text "|完成")
                            :on-click $ on-op $ WebOp :move-task tid |done
                          button $ {} (:class-name |action-link) (:disabled busy?) (:inner-text "|编辑")
                            :on-click $ on-op $ WebOp :start-edit-task task
                          button $ {} (:class-name "|action-link action-link-danger") (:disabled busy?) (:inner-text "|删除")
                            :on-click $ on-op $ WebOp :delete-task tid
                      true $ div
                        {} $ :class-name |task-actions-group
                        button $ {} (:class-name |action-link) (:disabled busy?) (:inner-text "|重开")
                          :on-click $ on-op $ WebOp :move-task tid |working
                        button $ {} (:class-name "|action-link action-link-danger") (:disabled busy?) (:inner-text "|删除")
                          :on-click $ on-op $ WebOp :delete-task tid
        'comp-topbar $ %{} 'CodeEntry $ :code
          quote $ defn comp-topbar (store)
            fn-type $ Fn AppStore $ -> Element
            let
                tasks $ :tasks store
                n-working $ .len $ tasks-in-group tasks |working
                n-pending $ .len $ tasks-in-group tasks |pending
                n-done $ :done-count store
                active $ :active-tab store
              div
                {} $ :class-name |topbar
                div
                  {} $ :class-name |topbar-inner
                  div
                    {} $ :class-name |brand
                    span $ {} $ :class-name |brand-logo
                    span $ {} (:class-name |brand-title) (:inner-text |Woodenlist)
                    match (:user store)
                      (:none)
                        span $ {}
                      (:some u)
                        span $ {} (:class-name |brand-user)
                          :inner-text $ str |@ $ :username u
                  match (:user store)
                    (:none)
                      span $ {}
                    (:some _)
                      div
                        {} $ :class-name |desktop-nav
                        button
                          {}
                            :class-name $ if
                              tab-eq? active $ TabKind :working
                              , "|nav-btn nav-btn-active" |nav-btn
                            :on-click $ on-op $ WebOp :set-tab (TabKind :working)
                          <> "|进行中"
                          if (> n-working 0)
                            span $ {} (:class-name |nav-count)
                              :inner-text $ str n-working
                            span $ {}
                        button
                          {}
                            :class-name $ if
                              tab-eq? active $ TabKind :pending
                              , "|nav-btn nav-btn-active" |nav-btn
                            :on-click $ on-op $ WebOp :set-tab (TabKind :pending)
                          <> "|待办"
                          if (> n-pending 0)
                            span $ {} (:class-name |nav-count)
                              :inner-text $ str n-pending
                            span $ {}
                        button
                          {}
                            :class-name $ if
                              tab-eq? active $ TabKind :done
                              , "|nav-btn nav-btn-active" |nav-btn
                            :on-click $ on-op $ WebOp :set-tab (TabKind :done)
                          <> "|已完成"
                          if (> n-done 0)
                            span $ {} (:class-name |nav-count)
                              :inner-text $ str n-done
                            span $ {}
                        button
                          {}
                            :class-name $ if
                              tab-eq? active $ TabKind :account
                              , "|nav-btn nav-btn-active" |nav-btn
                            :on-click $ on-op $ WebOp :set-tab (TabKind :account)
                          <> "|账号"
        'event-enter? $ %{} 'CodeEntry $ :code
          quote $ defn event-enter? (e)
            fn-type $ Fn RespoEvent (-> Bool) (:features :js-ffi)
            match
              js-nullish->option $ :key e
              (:some k) (= k |Enter)
              (:none) false
        'filter-tasks-by-group-loop $ %{} 'CodeEntry $ :code
          quote $ defn filter-tasks-by-group-loop (tasks group-name idx n acc)
            fn-type $ Fn (List TaskRecord) String Number Number (List TaskRecord)
              -> $ List TaskRecord
            if (>= idx n) acc $ match (.get tasks idx)
              (:none) acc
              (:some t)
                let
                    next-acc $ if
                      = (:group-name t) group-name
                      .append acc t
                      , acc
                  recur tasks group-name (+ idx 1) n next-acc
        'format-time-ms $ %{} 'CodeEntry $ :code
          quote $ defn format-time-ms (ms)
            fn-type $ Fn Number $ -> String
            let
                total-min $ floor $ /
                  + ms $ * 8 3600000
                  , 60000
                days-since-epoch $ floor $ / total-min 1440
                min-of-day $ - total-min $ * days-since-epoch 1440
                hh $ floor $ / min-of-day 60
                mm $ - min-of-day $ * hh 60
                z $ + days-since-epoch 719468
                era $ floor $ /
                  if (>= z 0) z $ - z 146096
                  , 146097
                doe $ - z $ * era 146097
                yoe $ floor $ /
                  -
                    +
                      - doe $ floor $ / doe 1460
                      floor $ / doe 36524
                    floor $ / doe 146096
                  , 365
                y $ + yoe $ * era 400
                doy $ - doe $ -
                  + (* 365 yoe)
                    floor $ / yoe 4
                  floor $ / yoe 100
                mp $ floor $ /
                  + (* 5 doy) 2
                  , 153
                d $ +
                  - doy $ floor $ /
                    + (* 153 mp) 2
                    , 5
                  , 1
                mo $ if (< mp 10) (+ mp 3) (- mp 9)
                yr $ if (<= mo 2) (+ y 1) y
              str yr |- (pad2 mo) |- (pad2 d) "| " (pad2 hh) |: $ pad2 mm
        'on-op $ %{} 'CodeEntry $ :code
          quote $ defn on-op (op)
            fn-type $ Fn WebOp $ ->
              Fn RespoEvent
                Fn WebOp (-> Unit) (:features :io :state)
                -> Unit
                :features :io :state
            fn (_e d!)
              fn-type $ Fn RespoEvent
                Fn WebOp (-> Unit) (:features :io :state)
                -> Unit
                :features :io :state
              d! op
        'open-qr-login-modal! $ %{} 'CodeEntry $ :code
          quote $ defn open-qr-login-modal! (_e _d!)
            fn-type $ Fn RespoEvent
              Fn WebOp (-> Unit) (:features :io :state)
              -> Unit
              :features :io :js-ffi :state
            let
                host $ js-cast js/window 'app.wasi.web-ui/QrLoginWindowHost
              host .show-qr-login!
              , &unit
        'open-qr-scan-modal! $ %{} 'CodeEntry $ :code
          quote $ defn open-qr-scan-modal! (_e _d!)
            fn-type $ Fn RespoEvent
              Fn WebOp (-> Unit) (:features :io :state)
              -> Unit
              :features :io :js-ffi :state
            let
                host $ js-cast js/window 'app.wasi.web-ui/QrLoginWindowHost
              host .scan-qr-login!
              , &unit
        'pad2 $ %{} 'CodeEntry $ :code
          quote $ defn pad2 (n)
            fn-type $ Fn Number $ -> String
            if (< n 10) (str |0 n) (str n)
        'read-event-value $ %{} 'CodeEntry $ :code
          quote $ defn read-event-value (e)
            fn-type $ Fn RespoEvent (-> String) (:features :js-ffi)
            let
                dom-ev $ :event e
              match
                js-nullish->option $ dom-ev :target
                (:none) |
                (:some target) (target :value)
        'tab-eq? $ %{} 'CodeEntry $ :code
          quote $ defn tab-eq? (a b)
            fn-type $ Fn TabKind TabKind $ -> Bool
            = (tab-tag a) (tab-tag b)
        'tab-tag $ %{} 'CodeEntry $ :code
          quote $ defn tab-tag (t)
            fn-type $ Fn TabKind $ -> String
            match t
              (:working) |working
              (:pending) |pending
              (:done) |done
              (:account) |account
        'tasks-in-group $ %{} 'CodeEntry $ :code
          quote $ defn tasks-in-group (tasks group-name)
            fn-type $ Fn (List TaskRecord) String $ -> (List TaskRecord)
            filter-tasks-by-group-loop tasks group-name 0 (.len tasks) ([])
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.web-ui $ :require
          app.wasi.domain :refer $ AuthUser TaskRecord
          app.wasi.web-types :refer $ AppStore AuthMode TabKind WebOp
          respo.core :refer $ <> button defcomp div input keyed-> keyed-element span
          respo.schema :refer $ ChildPair Component Element RespoEvent
