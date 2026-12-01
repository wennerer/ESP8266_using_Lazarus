unit esp_sleep;

{$mode objfpc}{$H+}

interface

uses
  ctypes;

type
  esp_err_t = cint;

  wifi_sleep_type_t = (
    WIFI_NONE_SLEEP_T = 0,
    WIFI_LIGHT_SLEEP_T,
    WIFI_MODEM_SLEEP_T
  );

  esp_sleep_mode_t = (
    ESP_CPU_WAIT = 0,
    ESP_CPU_LIGHTSLEEP
  );

  fpm_wakeup_cb = procedure; cdecl;

  esp_sleep_source_t = (
    ESP_SLEEP_WAKEUP_UNDEFINED,
    ESP_SLEEP_WAKEUP_ALL,
    ESP_SLEEP_WAKEUP_TIMER,
    ESP_SLEEP_WAKEUP_GPIO
  );

  gpio_int_type_t = LongInt; // aus gpio.pas übernehmen

procedure esp_deep_sleep(time_in_us: QWord); cdecl; external;

function esp_pm_configure(config: Pointer): esp_err_t; cdecl; external;

procedure esp_deep_sleep_set_rf_option(option: Byte); cdecl; external;

procedure esp_wifi_fpm_open; cdecl; external; deprecated;
procedure esp_wifi_fpm_close; cdecl; external; deprecated;
procedure esp_wifi_fpm_do_wakeup; cdecl; external; deprecated;

procedure esp_wifi_fpm_set_wakeup_cb(cb: fpm_wakeup_cb); cdecl; external; deprecated;

function esp_wifi_fpm_do_sleep(
  sleep_time_in_us: LongWord
): esp_err_t; cdecl; external; deprecated;

procedure esp_wifi_fpm_set_sleep_type(
  SleepType: wifi_sleep_type_t
); cdecl; external; deprecated;

function esp_wifi_fpm_get_sleep_type: wifi_sleep_type_t;
  cdecl; external; deprecated;

procedure esp_wifi_enable_gpio_wakeup(
  gpio_num: LongWord;
  intr_status: gpio_int_type_t
); cdecl; external; deprecated;

procedure esp_wifi_disable_gpio_wakeup;
  cdecl; external; deprecated;

function esp_sleep_enable_timer_wakeup(
  time_in_us: LongWord
): esp_err_t; cdecl; external;

function esp_light_sleep_start: esp_err_t;
  cdecl; external;

procedure esp_sleep_start;
  cdecl; external;

function esp_sleep_enable_gpio_wakeup: esp_err_t;
  cdecl; external;

function esp_sleep_disable_wakeup_source(
  source: esp_sleep_source_t
): esp_err_t; cdecl; external;

procedure esp_power_consumption_info(
  clear_old_data: Boolean
); cdecl; external;

implementation

end.
