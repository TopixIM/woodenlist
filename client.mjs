import { main$bang, reload$bang } from "./js-out/app.wasi.web.mjs";

main$bang();

if (import.meta.hot) {
  import.meta.hot.accept("./js-out/app.wasi.web.mjs", (main) => {
    main.reload$bang();
  });
}
