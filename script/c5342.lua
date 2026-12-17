-- WXDi-P07-010 でじたるあーや！Ⅲ
-- 【自】：このルリグがアタックしたとき、対戦相手のデッキの一番上を公開する。それがレベル１のシグニの場合、①を行う。レベル２のシグニの場合、②を行う。レベル３のシグニの場合、①か②を行う。スペルの場合、①と②を行う。
-- ①カードを１枚引く。
-- ②対戦相手は手札を１枚捨てる。
-- 【起】《ゲーム１回》《青×0》：対戦相手のシグニ１体を対象とし、それを裏向きにする。各アタックフェイズ開始時、裏向きのそれと同じ場所にシグニがない場合、対戦相手は《無》《無》を支払うか手札を２枚捨ててもよい。そうした場合、それを表向きにする。
local s,id=GetID()
function s.initial_effect(c)
  -- 공개한 카드는 처리 뒤 다시 뒷면(덱 위에 그대로, FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local x=aux.RevealTop(tp,1,1-tp):GetFirst()
    if not x then return end
    local m=0
    if x:IsType(TYPE_SPELL) then m=3
    elseif x:IsSigni() then
      local lv=x:GetLevel()
      if lv==1 then m=1 elseif lv==2 then m=2 elseif lv==3 then m=1<<Duel.SelectOption(tp,aux.Stringid(id,6),aux.Stringid(id,7)) end
    end
    if m&1~=0 then Duel.Draw(tp,1) end
    if m&2~=0 then aux.Discard(1-tp,1) end
  end)
  c:RegisterEffect(e1)
  -- 뒷면은 시그니 존의 뒷면 층 LAYER_FACEDOWN(용어집 「効果で裏向きになったカード」: 시그니가 아니고, 앞면으로 해도 새로 나온 것이 아니다). 붙은 카드는 룰 처리로 치우고 아래 카드는 남는다(FAQ 3). 내지 않으면 다음 어택 페이즈에 또 묻는다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local z=tc:GetZone()
    if not Duel.SetLayer(tc,LAYER_FACEDOWN,1-tp,z) then return end
    -- [の間] 各アタックフェイズ開始時(뒷면인 동안)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
    e1:SetCondition(function()
      if not tc:IsLocation(LOCATION_FACEDOWN) then return false end
      return Duel.GetMatchingGroup(function(y) return y:IsSigni() and y:GetZone()==z end,1-tp,LOCATION_SZONE,0,nil):GetCount()==0
    end)
    e1:SetOperation(function()
      local p=1-tp
      local opts,map={},{}
      if Duel.CanPayEna(p,"{C}{C}") then opts[#opts+1]=aux.Stringid(id,8) map[#map+1]=0 end
      if Duel.GetMatchingGroup(nil,p,LOCATION_HAND,0,nil):GetCount()>=2 then opts[#opts+1]=aux.Stringid(id,9) map[#map+1]=1 end
      if #opts==0 then return end
      opts[#opts+1]=aux.Stringid(id,10) map[#map+1]=2
      local m=map[Duel.SelectOption(p,table.unpack(opts))+1]
      local ok=(m==0 and Duel.PayEna(p,"{C}{C}")) or (m==1 and aux.Discard(p,2)==2)
      if ok and tc:IsLocation(LOCATION_FACEDOWN) then Duel.OpenLayer(tc) end
    end)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
