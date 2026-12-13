-- WXDi-P05-019 マキナネビュラ
-- 【出】：あなたのシグニ１体を対象とし、あなたのルリグトラッシュからルリグ１枚をそれの【ソウル】にする。
-- （【ソウル】はシグニに１枚まで付き、そのシグニが場を離れるとルリグトラッシュに置かれる）
-- 【出】《無》《無》：対戦相手のシグニ１体を対象とし、あなたのトラッシュからそれぞれ共通する色を持つカード１０枚をデッキに加えてシャッフルする。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or tc:GetSoul() then return end
    local g=Duel.GetMatchingGroup(s.IsLrigCard,tp,LOCATION_LTRASH,0,nil)
    if g:GetCount()>0 then Duel.Soul(Duel.SelectCards(tp,g,1,1):GetFirst(),tc) end
  end)
  c:RegisterEffect(e1)
  -- 「それぞれ共通する色」: 10장 모두가 공통으로 가진 색이 하나 있다(같은 문구의 WDK10-008 FAQ 2 「すべてが共通の色を持つ場合」. 무색은 색이 아니다)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{C}{C}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local g=Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil)
    local ok=false
    for _,col in ipairs{COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK} do
      if g:Filter(function(x) return x:GetColor()&col~=0 end,nil):GetCount()>=10 then ok=true end
    end
    if not ok or not Duel.SelectYesNo(tp) then return end
    Duel.SetSelectCheck(function(sg)
      if sg:GetCount()~=10 then return true end
      local all=0x1F
      for x in sg:Iter() do all=all&x:GetColor() end
      return all~=0
    end)
    local sel=Duel.SelectCards(tp,g,10,10)
    if sel:GetCount()<10 then return end
    Duel.SendToDeckShuffle(sel,tp)
    if tc and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e2)
end
function s.IsLrigCard(x) return x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG) end
