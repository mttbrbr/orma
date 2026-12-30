{{flutter_js}}
{{flutter_build_config}}

if (new URLSearchParams(location.search).get('lang') === 'en') {
  document.documentElement.lang = 'en';
  document.getElementById('note').textContent = 'Demo · made-up runs';
  document.getElementById('loading').textContent = 'Loading…';
  document.getElementById('licenses').textContent = 'Licences';
  const back = document.getElementById('back');
  back.textContent = 'Back to the site';
  back.href = '../en/index.html';
}

_flutter.loader.load({
  onEntrypointLoaded: async (init) => {
    const engine = await init.initializeEngine({
      hostElement: document.getElementById('app'),
      // Caratteri di riserva: mai da fonts.gstatic.com.
      fontFallbackBaseUrl: 'fonts/',
    });
    document.getElementById('loading').remove();
    await engine.runApp();
  },
});
