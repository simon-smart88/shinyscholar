// Adapted from MetaInsight (GPL-3)
// https://github.com/CRSU-Apps/MetaInsight/blob/main/inst/shiny/www/js/app.js

// Pass the cookies to Shiny as input$cookies
function getCookies(){
  var res = Cookies.get();
  Shiny.setInputValue('cookies', res);
}

// Once Shiny is connected, load the cookies
$(document).on('shiny:connected', function(ev){
  getCookies();
})

// Set a cookie and update input$cookies
Shiny.addCustomMessageHandler('cookie-set', function(msg){
  Cookies.set(msg.name, msg.value, { expires: 365 });
  getCookies();
})

// Set a secure cookie (when running over HTTPS) and update input$cookies
Shiny.addCustomMessageHandler('cookie-set-secure', function(msg){
  Cookies.set(msg.name, msg.value, { expires: 365, sameSite: 'none', secure: true });
  getCookies();
})

// Remove a cookie and update input$cookies
Shiny.addCustomMessageHandler('cookie-remove', function(msg){
  Cookies.remove(msg.name);
  getCookies();
})
