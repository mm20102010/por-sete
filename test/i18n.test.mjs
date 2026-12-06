import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import vm from 'node:vm';
import {SUPPORTED_LANGUAGES, translate, getTranslationKeys, matchLanguage, deviceLanguage, orderedLanguages} from '../public/i18n.js';
const languages=['pt-BR','en','es','ja-JP','zh-CN','zh-TW','ko-KR','de-DE','fr-FR','it-IT'];
const placeholders = s => [...s.matchAll(/\{([a-zA-Z0-9_]+)\}/g)].map(m=>m[1]).sort();
test('PT EN ES e sete novos idiomas com catálogo completo e placeholders preservados',()=>{
  assert.deepEqual(Object.keys(SUPPORTED_LANGUAGES),languages);
  for(const l of languages){
    assert.deepEqual(getTranslationKeys(l).sort(),getTranslationKeys('en').sort());
    for(const k of getTranslationKeys('en')) {
      const value=translate(l,k);assert.ok(value && value!==k,`${l}: ${k}`);
      assert.deepEqual(placeholders(value),placeholders(translate('en',k)),`${l}: ${k}`);
    }
  }
});
test('ordem: idioma do aparelho primeiro, sem duplicatas e com fallback preservado',()=>{
  const variants={'pt-PT':'pt-BR','en-GB':'en','es-MX':'es','ja':'ja-JP','zh-Hans':'zh-CN','zh-Hant':'zh-TW','zh-HK':'zh-TW','zh-MO':'zh-TW','zh-Hans-HK':'zh-CN','zh-Hant-CN':'zh-TW','ko':'ko-KR','de-AT':'de-DE','fr-CA':'fr-FR','it-CH':'it-IT'};
  for (const [tag,expected] of Object.entries(variants)){
    const nav={language:tag,languages:[tag]};
    assert.equal(matchLanguage(tag),expected);assert.equal(deviceLanguage(nav),expected);
    assert.deepEqual(orderedLanguages(nav),[expected,...languages.filter(l=>l!==expected)]);
  }
  assert.equal(matchLanguage('nl-NL'),null);
  assert.equal(deviceLanguage({languages:['nl-NL']}),'pt-BR');
  assert.deepEqual(orderedLanguages({language:'nl-NL',languages:['nl-NL','de-DE']}),languages);
  assert.equal(deviceLanguage({languages:['nl-NL','de-DE']}),'de-DE');
});
test('boot e mensagem de erro usam as mesmas traduções que o app, incluindo modo automático',()=>{
  const html=fs.readFileSync('public/index.html','utf8');const script=html.match(/<script>\s*([\s\S]+?)<\/script>/)[1];
  for(const lang of languages) for(const saved of ['auto',lang]){
    const boot={};const window={setTimeout(){}};const document={documentElement:{},getElementById:()=>boot};
    vm.runInNewContext(script,{document,window,navigator:{language:lang,languages:[lang]},localStorage:{getItem:()=>saved}});
    assert.equal(document.documentElement.lang,lang);assert.equal(boot.textContent,translate(lang,'loading'));
    assert.equal(window.__porSeteBootLocale.error[lang],translate(lang,'startupError'));
    assert.equal(window.__porSeteBootLocale.reload[lang],translate(lang,'reload'));
  }
});
