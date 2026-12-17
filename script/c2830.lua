-- WX16-003 ママ♥４　MODE２
-- 【自】：あなたか対戦相手がアーツを使用したとき、あなたは自分のエナゾーンから＜英知＞のシグニ１枚を対象とし、それがこのターンにそのプレイヤーが最初に使用したアーツだった場合、それを手札に加えるかデッキの一番上のカードをエナゾーンに置いてもよい。
-- 【起】カンニング《アタックフェイズアイコン》《コインアイコン》：あなたのシグニ１体を対象とし、それにあなたの手札からカード１枚を裏向きで付ける。そのシグニが場を離れる場合、追加でこれによって付けたカードを公開し手札に戻す。この方法でシグニを公開したとき、そのカードと同じレベルの対戦相手のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_USE_CARD)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp,eg,ep) return eg:GetFirst():IsType(TYPE_ARTS) and Duel.GetArtsUsedCount(ep)==1 end)
  e1:SetOperation(function(e,tp)
    local x=Duel.SelectTarget(tp,function(x) return x:IsSigni() and (x:IsClass(0,RACE_EICHI)) end,tp,LOCATION_ENA,0,0,1,nil):GetFirst()
    if not x then return end
    if Duel.SelectOption(tp,x,aux.STR.TO_HAND,aux.STR.ENA_CHARGE1)==0 then Duel.SendToHand(x) else Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e1)
  -- 【起】カンニング: 내 시그니에 패 1장을 뒷면으로 붙인다. 그 시그니가 떠나는 경우 추가로 공개해 패에(반드시, FAQ 7),
  -- 그렇게 시그니를 공개했으면 같은 레벨의 상대 시그니 1체를 바니시(스펠이면 없음, FAQ 5. 여러 번 붙여도 각각, FAQ 4)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetProperty(EFFECT_FLAG_COIN_TECH)  -- コイン技「カンニング」
  e2:SetRange(LOCATION_LRIG)
  e2:SetTiming(TIMING_ATTACK)
  e2:SetCoinCost(1)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>0 end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local host=Duel.GetFirstTarget()
    if not (host and host:IsRelateToEffect(e)) then return end
    local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil),1,1):GetFirst()
    if not (x and Duel.AttachFaceDown(x,host)) then return end
    local m=Effect.CreateEffect(e:GetHandler())
    m:SetType(EFFECT_TYPE_SINGLE)
    m:SetCode(EFFECT_ATTACH_RETURN)
    x:RegisterEffect(m)
    -- 「この方法でシグニを公開したとき」
    local t=Effect.CreateEffect(e:GetHandler())
    t:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    t:SetCode(EVENT_ATTACH_RETURNED)
    t:SetCountLimit(1)
    t:SetCondition(function(e2,tp2,eg) return eg:GetFirst()==x and x:IsSigni() end)
    t:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      local lv=x:GetLevel()
      Duel.SelectTarget(tp2,function(y) return y:IsSigni() and y:GetLevel()==lv end,tp2,0,LOCATION_SZONE,1,1,nil)
    end)
    t:SetOperation(function(e2)
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e2) then Duel.Banish(tc) end
    end)
    Duel.RegisterEffect(t,tp)
  end)
  c:RegisterEffect(e2)
end
