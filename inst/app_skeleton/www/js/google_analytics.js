// Adapted from MetaInsight (GPL-3)
// https://github.com/CRSU-Apps/MetaInsight/blob/main/inst/shiny/www/js/google_analytics.js

// Import the Google tag
var js = document.createElement("script");
js.type = "text/javascript";
js.src = "https://www.googletagmanager.com/gtag/js?id=<<GOOGLE_ANALYTICS_ID>>";
document.body.appendChild(js);

window.dataLayer = window.dataLayer || [];
function gtag(){dataLayer.push(arguments);}
gtag('js', new Date());
gtag('config', '<<GOOGLE_ANALYTICS_ID>>');

// Record an event, e.g. when a module is selected
Shiny.addCustomMessageHandler('add-event', function(msg){
  gtag('event', msg.value, {
    'event_value': msg.value
  });
})
