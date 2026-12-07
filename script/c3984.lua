-- WX25-P2-009 シザー・ハンズ
-- このゲームの間、あなたは以下の能力を得る。
-- 『【自】《ゲーム１回》：対戦相手のライフクロスが０枚になったとき、次に対戦相手が行うリフレッシュは「自分のトラッシュにあるすべてのカードをデッキに加えてシャッフルし、ルリグデッキからカード１枚をルリグトラッシュに置く。」になる。
-- 【自】《自分ターン》《ターン１回》：あなたか対戦相手のデッキからカードが１枚以上トラッシュに置かれたとき、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－5000する。』
-- (2025-10-17 誤表記 수정 뒤 문장: 「デッキの上から」→「デッキから」)
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    -- [の間] 「このゲームの間」 플레이어가 얻는 【自】《ゲーム１回》
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(EVENT_LIFE_LEFT)
    e1:SetCountLimit(1,true)
    e1:SetCondition(function(e2,tp2,eg,ep) return ep~=tp2 and Duel.GetLifetopGroup(1-tp2,1):GetCount()==0 end)
    e1:SetOperation(function(e2,tp2)
      -- [の間] 「次に対戦相手が行うリフレッシュ」 한 번
      local e3=Effect.CreateEffect(h)
      e3:SetType(EFFECT_TYPE_FIELD)
      e3:SetCode(EFFECT_REFRESH_LDECK)
      e3:SetProperty(EFFECT_FLAG_NEXT_USE)
      e3:SetTargetRange(0,1)
      Duel.RegisterEffect(e3,tp2)
    end)
    Duel.RegisterEffect(e1,tp)
    -- [の間] 「このゲームの間」 플레이어가 얻는 【自】《自分ターン》《ターン１回》
    local e2=Effect.CreateEffect(h)
    e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e2:SetDescription(aux.Ability(id,1))
    e2:SetCode(EVENT_DECK_TO_TRASH)
    e2:SetCountLimit(1)
    e2:SetCondition(function(e3,tp2) return Duel.GetTurnPlayer()==tp2 end)
    e2:SetTarget(function(e3,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp2,Card.IsSigni,tp2,0,LOCATION_SIGNI,1,1,nil)
    end)
    -- 플레이어 효과는 핸들러가 없어 이 아츠로 건다
    e2:SetOperation(function(e3)
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e3) then aux.AddPower(e,tc,-5000) end
    end)
    Duel.RegisterEffect(e2,tp)
  end)
  c:RegisterEffect(e1)
end
