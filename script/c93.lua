-- PR-194 ｉｎｆｅｃｔｅｄ　ＷＩＸＯＳＳ
-- ゲームを開始する際に、このルリグを表向きにしたとき、＜タマ＞・＜花代＞・＜ピルルク＞・＜緑子＞・＜ウリス＞から１つを選択する。このルリグは選択されたルリグタイプを持つ。
local s,id=GetID()
function s.initial_effect(c)
  -- 선공부터 고르고, 상대의 레벨 0 루리그를 본 뒤 골라도 된다(FAQ 2·3). 고른 타입이 없는 루리그로는 그로우할 수 없다(FAQ 4)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_OPEN)
  e1:SetOperation(function(e,tp)
    local types={LRIG_TAMA,LRIG_HANAYO,LRIG_PIRULUK,LRIG_MIDORIKO,LRIG_URITH}
    local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2),aux.Stringid(id,3),aux.Stringid(id,4))
    Duel.SetLrigType(e:GetHandler(),types[m+1])
  end)
  c:RegisterEffect(e1)
end
